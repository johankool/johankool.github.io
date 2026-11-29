import ElementaryUI
import RulerKit

@View
struct MathRulerApp {
    @State var ruler = SlideRule()
    @State var width: Double = Browser.innerWidth
    /// The operation someone picked, while they choose what to keep.
    @State var switching: Operation? = nil
    /// Whether the overview of all rulers is open.
    @State var choosing = false
    /// Whether the help is open, on small screens where it doesn't fit under the ruler.
    @State var helping = false

    func pick(_ operation: Operation) {
        guard operation != ruler.operation else { return }
        switching = operation
    }

    func choose(_ operation: Operation?) {
        // Blur first: removing a focused element trips ElementaryUI's focus handling.
        Browser.blurActiveElement()
        choosing = false
        if let operation { pick(operation) }
    }

    func finishSwitch(_ keep: SlideRule.Keep?) {
        Browser.blurActiveElement()
        if let keep, let target = switching, var switched = ruler.switched(to: target, keeping: keep) {
            // A new kind of scale starts from its own zoom, so bring everything into view.
            switched.reveal(width: width, force: keep == .fresh || switched.pxPerUnit != ruler.pxPerUnit || switched.scale != ruler.scale)
            ruler = switched
        }
        switching = nil
    }

    var body: some View {
        div(.class("mr-app")) {
            RulerPicker(current: ruler.operation, open: { choosing = true })
            SlideRuleView(ruler: $ruler, width: width)
            EquationView(ruler: $ruler, width: width)
            // Small screens: the explanations wait behind this button instead of filling the page.
            div(.class("mr-help-open")) {
                button(.class("mr-tool mr-tool-wide"), .custom(name: "aria-haspopup", value: "dialog")) { "Help" }
                    .onClick { helping = true }
            }
            HowItWorks(operation: ruler.operation)
            if helping {
                HelpDialog(operation: ruler.operation, close: {
                    Browser.blurActiveElement()
                    helping = false
                })
            }
            if choosing {
                RulerOverview(current: ruler.operation, choose: choose)
            }
            if let target = switching {
                SwitchDialog(ruler: ruler, target: target, finish: finishSwitch)
            }
        }
        .onAppear {
            var revealed = ruler
            revealed.reveal(width: width)
            ruler = revealed
            Browser.observeWidth { newWidth in
                width = newWidth
            }
        }
    }
}

/// The current ruler, in the hero's colour band, with a button to pick another one.
@View
struct RulerPicker {
    var current: Operation
    var open: () -> Void

    var body: some View {
        nav(.class("mr-picker"), .custom(name: "aria-label", value: "Ruler")) {
            span(.class("mr-pick mr-pick-current"), .custom(name: "aria-label", value: "Current ruler: " + current.title)) {
                current.title
            }
            button(.class("mr-pick mr-pick-other"), .custom(name: "aria-haspopup", value: "dialog")) {
                "Pick another ruler"
            }
            .onClick { open() }
        }
    }
}

/// The rulers, in groups.
enum RulerCategory: CaseIterable {
    case adding, multiplying, powers, logarithms, trigonometry, hyperbolic, converting

    var name: String {
        switch self {
        case .adding: return "Adding and subtracting"
        case .multiplying: return "Multiplying and dividing"
        case .powers: return "Powers and roots"
        case .logarithms: return "Logarithms"
        case .trigonometry: return "Angles"
        case .hyperbolic: return "Hyperbolic functions"
        case .converting: return "Converting"
        }
    }

    var note: String {
        switch self {
        case .adding: return "Plain rulers, side by side."
        case .multiplying: return "Log scales, where lengths stand for factors."
        case .powers: return "Log scales with decades packed together, and log-log scales for any power."
        case .logarithms: return "How far along a log scale a number sits, in any base."
        case .trigonometry: return "sin, cos and tan of an angle in degrees, and back again."
        case .hyperbolic: return "Cousins of sin, cos and tan, built from e\u{1D2C}."
        case .converting: return "Two plain scales, one stretched by a fixed number."
        }
    }

    var operations: [Operation] {
        switch self {
        case .adding: return [.addition, .subtraction, .negation]
        case .multiplying: return [.multiplication, .division, .reciprocal]
        case .powers: return [.power, .root, .square, .squareRoot, .cube, .cubeRoot]
        case .logarithms: return [.logBase, .logarithm, .exponential, .naturalLogarithm, .naturalExponential]
        case .trigonometry: return [.sine, .cosine, .tangent, .arcsine, .arccosine, .arctangent]
        case .hyperbolic: return [.hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent]
        case .converting: return [.degreesToRadians, .piTimes]
        }
    }
}

/// All rulers at a glance, grouped, with the current one highlighted.
@View
struct RulerOverview {
    var current: Operation
    var choose: (Operation?) -> Void
    @FocusState var focused: Operation?

    func key(_ event: KeyEvent) {
        if NumberFormat.same(event.key, "Escape") {
            event.preventDefault()
            choose(nil)
        }
    }

    var body: some View {
        div(.class("mr-dialog-backdrop")) {
            div(
                .class("mr-dialog mr-overview"),
                .role("dialog"),
                .custom(name: "aria-modal", value: "true"),
                .custom(name: "aria-labelledby", value: "mr-overview-title")
            ) {
                h2(.id("mr-overview-title")) { "Pick a ruler" }
                ForEach(RulerCategory.allCases, id: { $0 }) { category in
                    RulerGroup(category: category, current: current, choose: choose, focused: $focused)
                }
                button(.class("mr-dialog-cancel")) { "Cancel" }
                    .onClick { choose(nil) }
            }
            .onKey { key($0) }
        }
        .onAppear { focused = current }
    }
}

/// How the current ruler works, as an overlay on small screens.
@View
struct HelpDialog {
    var operation: Operation
    var close: () -> Void

    func key(_ event: KeyEvent) {
        if NumberFormat.same(event.key, "Escape") {
            event.preventDefault()
            close()
        }
    }

    var body: some View {
        div(.class("mr-dialog-backdrop")) {
            div(
                .class("mr-dialog mr-help-dialog"),
                .role("dialog"),
                .custom(name: "aria-modal", value: "true"),
                .custom(name: "aria-labelledby", value: "mr-help-title")
            ) {
                h2(.id("mr-help-title")) { operation.title }
                HowItWorks(operation: operation)
                p(.class("mr-tip")) {
                    "Type a number into A, B or C and the ruler follows. Zoom in with + to step through decimals."
                }
                p(.class("mr-install")) {
                    "Add the Math Ruler to your Home Screen to use it like an app, full screen. On iPhone and iPad, tap Share, then Add to Home Screen. On Android, open the browser menu and choose Add to Home screen."
                }
                button(.class("mr-dialog-cancel")) { "Done" }
                    .onClick { close() }
            }
            .onKey { key($0) }
        }
    }
}

@View
struct RulerGroup {
    var category: RulerCategory
    var current: Operation
    var choose: (Operation?) -> Void
    var focused: FocusState<Operation?>.Binding

    var body: some View {
        section(.class("mr-group")) {
            h3 { category.name }
            p(.class("mr-group-note")) { category.note }
            div(.class("mr-group-rulers")) {
                ForEach(category.operations, id: { $0 }) { operation in
                    button(
                        .class(operation == current ? "mr-pick mr-pick-current" : "mr-pick"),
                        .custom(name: "aria-pressed", value: operation == current ? "true" : "false")
                    ) {
                        operation.title
                    }
                    .focused(focused, equals: operation)
                    // Picking the current one just closes the overview.
                    .onClick { choose(operation == current ? nil : operation) }
                }
            }
        }
    }
}

/// Asks what to hold on to when switching rulers, showing where each choice leads.
@View
struct SwitchDialog {
    var ruler: SlideRule
    var target: Operation
    var finish: (SlideRule.Keep?) -> Void
    @FocusState var firstFocused: SlideRule.Keep?

    func title(_ keep: SlideRule.Keep) -> String {
        switch keep {
        case .scales:
            return "Leave the scales where they are"
        case let .values(first, second):
            return "Keep " + first.letter + " and " + second.letter
        case let .value(field):
            return "Keep " + field.letter
        case .fresh:
            return "Start fresh"
        }
    }

    func equation(_ rule: SlideRule) -> String {
        // A negative second number goes in brackets: 3 − (−4), not 3 − −4.
        let b = NumberFormat.format(rule.b)
        let operand = rule.b < 0 ? "(" + b + ")" : b
        return rule.operation.written(a: NumberFormat.format(rule.a), b: operand, c: NumberFormat.format(rule.c))
    }

    /// Why a choice can't be made.
    func note(_ keep: SlideRule.Keep) -> String {
        if case let .value(field) = keep, ruler.value(field).isNaN { return "No " + field.letter + " to keep" }
        if (target == .sine || target == .cosine), keep == .value(.c) { return "Needs C from \u{2212}1 to 1" }
        if (target == .arcsine || target == .arccosine), keep == .value(.a) { return "Needs A from \u{2212}1 to 1" }
        // Only blame the sign when a kept value really is 0 or below.
        let kept: [Double]
        switch keep {
        case let .value(field): kept = [ruler.value(field)]
        case let .values(first, second): kept = [ruler.value(first), ruler.value(second)]
        default: kept = []
        }
        if target.scale == .logarithmic && kept.contains(where: { $0 <= 0 }) { return "Needs numbers above 0" }
        return "Out of reach"
    }

    func key(_ event: KeyEvent) {
        if NumberFormat.same(event.key, "Escape") {
            event.preventDefault()
            finish(nil)
        }
    }

    var body: some View {
        div(.class("mr-dialog-backdrop")) {
            div(
                .class("mr-dialog"),
                .role("dialog"),
                .custom(name: "aria-modal", value: "true"),
                .custom(name: "aria-labelledby", value: "mr-dialog-title")
            ) {
                h2(.id("mr-dialog-title")) { "Switch to " + target.title }
                p { "Right now it says " + equation(ruler) + ". What should stay?" }
                div(.class("mr-options")) {
                    ForEach(ruler.keepOptions(switchingTo: target), id: { $0 }) { keep in
                        if let result = ruler.switched(to: target, keeping: keep) {
                            button(.class("mr-option")) {
                                span(.class("mr-option-title")) { title(keep) }
                                span(.class("mr-option-equation")) { equation(result) }
                            }
                            .focused($firstFocused, equals: keep)
                            .onClick { finish(keep) }
                        } else {
                            // Shown, but out of reach: log scales only hold numbers above 0.
                            button(.class("mr-option"), .disabled) {
                                span(.class("mr-option-title")) { title(keep) }
                                span(.class("mr-option-note")) { note(keep) }
                            }
                        }
                    }
                }
                button(.class("mr-dialog-cancel")) { "Cancel" }
                    .onClick { finish(nil) }
            }
            .onKey { key($0) }
        }
        .onAppear {
            // Focus the first choice that's possible.
            firstFocused = ruler.keepOptions(switchingTo: target).first { ruler.switched(to: target, keeping: $0) != nil }
        }
    }
}

/// What each handle does, for the current ruler.
@View
struct HowItWorks {
    var operation: Operation

    struct Item {
        var title: String
        var text: String
    }

    var items: [Item] {
        switch operation {
        case .addition:
            return [
                Item(title: "Slide the top scale", text: "A changes, B stays. C moves along with A."),
                Item(title: "Slide the bottom scale", text: "A and B trade, and C stays put. Many sums, one answer."),
                Item(title: "Slide the glass", text: "B changes, and C follows it one for one."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once, so you can wander off to negative numbers or far beyond."),
            ]
        case .subtraction:
            return [
                Item(title: "Slide the top scale", text: "A and C change together, B stays. Start higher, end higher."),
                Item(title: "Slide the bottom scale", text: "B and C trade, and A stays put. Take more away and less is left."),
                Item(title: "Slide the glass", text: "A and B change together, and C stays put. Same difference."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once, so you can wander off to negative numbers or far beyond."),
            ]
        case .multiplication:
            return [
                Item(title: "Slide the top scale", text: "A changes, B stays. C grows and shrinks with A."),
                Item(title: "Slide the bottom scale", text: "A and B trade, and C stays put. Double one, halve the other."),
                Item(title: "Slide the glass", text: "B changes, and C follows it, always A times as big."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once. Each step to the right is a factor, and every factor of ten looks the same."),
            ]
        case .square:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, its square right above it. Double A and C grows four times."),
                Item(title: "Two decades in one", text: "The top scale packs 1 to 100 into the length of 1 to 10, so every reading on it is the square."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once. Wander off to tiny or huge numbers; every factor of ten looks the same."),
            ]
        case .squareRoot:
            return [
                Item(title: "Slide the glass", text: "A is on the top scale, its square root right below it. Make A a hundred times bigger and C grows ten times."),
                Item(title: "Two decades in one", text: "The top scale packs 1 to 100 into the length of 1 to 10, so the bottom scale shows halfway, in factors."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once. Wander off to tiny or huge numbers; every factor of ten looks the same."),
            ]
        case .cube:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, its cube right above it. Double A and C grows eight times."),
                Item(title: "Three decades in one", text: "The top scale packs 1 to 1000 into the length of 1 to 10, so every reading on it is the cube."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once. Wander off to tiny or huge numbers; every factor of ten looks the same."),
            ]
        case .cubeRoot:
            return [
                Item(title: "Slide the glass", text: "A is on the top scale, its cube root right below it. Make A a thousand times bigger and C grows ten times."),
                Item(title: "Three decades in one", text: "The top scale packs 1 to 1000 into the length of 1 to 10, so the bottom scale shows a third of the way, in factors."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once. Wander off to tiny or huge numbers; every factor of ten looks the same."),
            ]
        case .exponential:
            return [
                Item(title: "Slide the glass", text: "A is on the top scale, 10 to that power right below it. Add 1 to A and C grows ten times."),
                Item(title: "Steps become factors", text: "Equal steps along the top scale are equal factors on the bottom: every " + NumberFormat.format(0.3) + " or so doubles C."),
                Item(title: "Below 0", text: "A negative power gives a number below 1: 10 to the \u{2212}1 is " + NumberFormat.format(0.1) + "."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .sine:
            return [
                Item(title: "Slide the glass", text: "A is an angle on the top scale, its sine right below it. Keep going and the sine swings from 0 up to 1, down to \u{2212}1 and back, every 360\u{00B0}."),
                Item(title: "Bunched up at the top", text: "Near 90\u{00B0} the sine hardly changes, so its marks crowd together. Near 0\u{00B0} it changes fastest."),
                Item(title: "Many answers", text: "sin 30\u{00B0} and sin 150\u{00B0} are both " + NumberFormat.format(0.5) + ". Type a C and the glass goes to the angle nearest to where it is."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .cosine:
            return [
                Item(title: "Slide the glass", text: "A is an angle on the top scale, its cosine right below it. It starts at 1 for 0\u{00B0}, and swings down to \u{2212}1 at 180\u{00B0}."),
                Item(title: "A sine, shifted", text: "The cosine scale is the sine scale moved 90\u{00B0} to the left: cos A = sin(A + 90\u{00B0})."),
                Item(title: "Many answers", text: "cos 60\u{00B0} and cos \u{2212}60\u{00B0} are both " + NumberFormat.format(0.5) + ". Type a C and the glass goes to the angle nearest to where it is."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .tangent:
            return [
                Item(title: "Slide the glass", text: "A is an angle on the top scale, its tangent right below it: how steep a slope at that angle is. 45\u{00B0} climbs 1 for every 1 across."),
                Item(title: "Off to infinity", text: "Towards 90\u{00B0} the slope gets steeper without end, and the numbers run away. At 90\u{00B0} itself there is no tangent."),
                Item(title: "Every 180\u{00B0}", text: "Past 90\u{00B0} the tangent comes back from far below 0 and climbs again, the same every half turn."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .naturalLogarithm:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, its natural logarithm right above it. Multiply A by e, about " + NumberFormat.format(2.718282) + ", and C goes up by one."),
                Item(title: "Powers of e", text: "The top scale counts in powers of e instead of ten, so one decade below is " + NumberFormat.format(2.302585) + " on top: ln 10."),
                Item(title: "Below 1", text: "Between 0 and 1 the logarithm is negative: ln of 1 / e is \u{2212}1."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .naturalExponential:
            return [
                Item(title: "Slide the glass", text: "A is on the top scale, e to that power right below it. Add 1 to A and C grows e times, about " + NumberFormat.format(2.718282) + "."),
                Item(title: "Growth", text: "e\u{1D2C} is how things grow when they grow in proportion to their size: every " + NumberFormat.format(0.693147) + " doubles C."),
                Item(title: "Below 0", text: "A negative power gives a number below 1, shrinking towards 0 but never reaching it."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .power:
            return [
                Item(title: "Slide the top scale", text: "A changes on the log-log scale, B stays. C follows: the same power of a bigger number."),
                Item(title: "Slide the bottom scale", text: "A and B trade, and C stays put: 2\u{2076} and 4\u{00B3} and 8\u{00B2} are all 64."),
                Item(title: "Slide the glass", text: "B changes, and C climbs fast: each step of B multiplies log C."),
                Item(title: "Below 1", text: "Numbers below 1 have their own LL0 scale, where each sits in the place of its reciprocal: " + NumberFormat.format(0.5) + " where 2 is. Switch with the button under the ruler; powers stay on their side of 1."),
            ]
        case .root:
            return [
                Item(title: "Slide the top scale", text: "C changes on the log-log scale. With B kept, A follows: C multiplied by itself B times."),
                Item(title: "Slide the bottom scale", text: "B and C trade, and A stays put: the square root of 64 is 8, the cube root 4, the sixth root 2."),
                Item(title: "Slide the glass", text: "B changes and A with it. A bigger root of the same A is a smaller C, closer to 1."),
                Item(title: "Below 1", text: "Numbers below 1 have their own LL0 scale, where each sits in the place of its reciprocal: " + NumberFormat.format(0.5) + " where 2 is. Switch with the button under the ruler; powers stay on their side of 1."),
            ]
        case .logBase:
            return [
                Item(title: "Slide the top scale", text: "The base B changes on the log-log scale. With A kept, a bigger base needs a smaller C."),
                Item(title: "Slide the bottom scale", text: "B and C trade, and A stays put: log\u{2082} 64 = 6 and log\u{2088} 64 = 2."),
                Item(title: "Slide the glass", text: "C changes, and A climbs with it: C counts how many times B multiplies into A."),
                Item(title: "Below 1", text: "Numbers below 1 have their own LL0 scale, where each sits in the place of its reciprocal: " + NumberFormat.format(0.5) + " where 2 is. Switch with the button under the ruler; powers stay on their side of 1."),
            ]
        case .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent:
            let shape: String
            switch operation {
            case .hyperbolicSine: shape = "sinh A is (e\u{1D2C} \u{2212} e\u{207B}\u{1D2C}) / 2: it climbs without end, slowly at first, then like e\u{1D2C} / 2."
            case .hyperbolicCosine: shape = "cosh A is (e\u{1D2C} + e\u{207B}\u{1D2C}) / 2: the shape of a hanging chain, 1 at the bottom and climbing on both sides."
            default: shape = "tanh A is sinh A / cosh A: it creeps towards 1 and \u{2212}1 but never gets there."
            }
            return [
                Item(title: "Slide the glass", text: "A is on the top scale, its value right below it. The marks bunch up where it changes slowly."),
                Item(title: "The shape", text: shape),
                Item(title: "Typing", text: operation == .hyperbolicCosine ? "Two numbers share each cosh, one on each side of 0. Type a C and the glass stays on the side it\u{2019}s on." : "Type a C and the glass goes to the one A that gives it."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .negation:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, \u{2212}A right above it. Move A right and C moves left."),
                Item(title: "A mirror at 0", text: "The top scale is the bottom one turned around, with both 0s lined up."),
                Item(title: "Twice is back", text: "\u{2212}(\u{2212}3) = 3: mirroring twice brings you back."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .degreesToRadians:
            return [
                Item(title: "Slide the glass", text: "A is an angle in degrees on the bottom scale, the same angle in radians right above."),
                Item(title: "Half a turn is \u{03C0}", text: "180\u{00B0} is \u{03C0} radians, about " + NumberFormat.format(3.141593) + ". A radian is the angle where the arc is as long as the radius: about 57\u{00B0}."),
                Item(title: "Type either one", text: "Type radians in C to get degrees in A."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .piTimes:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, \u{03C0} times A right above it. A circle A across is C around."),
                Item(title: "Stretched by \u{03C0}", text: "The top scale is the bottom one stretched by about " + NumberFormat.format(3.141593) + ", so its marks sit closer together."),
                Item(title: "Type either one", text: "Type a C to divide by \u{03C0}."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .arcsine, .arccosine, .arctangent:
            let name = operation == .arcsine ? "sine" : (operation == .arccosine ? "cosine" : "tangent")
            let range = operation == .arccosine ? "0\u{00B0} and 180\u{00B0}" : "\u{2212}90\u{00B0} and 90\u{00B0}"
            return [
                Item(title: "Slide the glass", text: "A is on the " + name + " scale, and the angle that has it right above. The glass snaps to the marks on the " + name + " scale."),
                Item(title: "One angle of many", text: "Lots of angles share a " + name + ", and the glass can find them all. A calculator gives the one between " + range + ", the shaded part of the top scale. Type an A and the glass goes to the angle nearest to where it is."),
                Item(title: "Back and forth", text: "It\u{2019}s the " + operation.forwardTitle + " ruler read the other way. Switch between them and leave the scales where they are."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .reciprocal:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, 1 / A right above it. Double A and C halves."),
                Item(title: "A scale backwards", text: "The top scale is the same log scale, run from right to left. A factor up below is the same factor down above."),
                Item(title: "Mirror at 1", text: "Above 1 gives below 1, and the other way round: 1 / 4 = " + NumberFormat.format(0.25) + ", and 1 / " + NumberFormat.format(0.25) + " = 4."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .logarithm:
            return [
                Item(title: "Slide the glass", text: "A is on the bottom scale, its logarithm right above it. Multiply A by ten and C goes up by one."),
                Item(title: "How far along", text: "The top scale is a plain ruler in decades: C says how many factors of ten it takes to get from 1 to A."),
                Item(title: "Below 1", text: "Between 0 and 1 the logarithm is negative: " + NumberFormat.format(0.1) + " is one decade down, so log " + NumberFormat.format(0.1) + " = \u{2212}1."),
                Item(title: "Drag either scale", text: "The scales move together here, like the fixed scales of a real slide rule. Only the glass changes A."),
            ]
        case .division:
            return [
                Item(title: "Slide the top scale", text: "A and C grow and shrink together, B stays."),
                Item(title: "Slide the bottom scale", text: "B and C trade, and A stays put. Share among more, and each gets less."),
                Item(title: "Slide the glass", text: "A and B grow together, and C stays put. Double both, same answer."),
                Item(title: "Drag the bottom strip", text: "Everything moves at once. Each step to the right is a factor, and every factor of ten looks the same."),
            ]
        }
    }

    var reading: String {
        switch operation {
        case .addition:
            return "Read A above the bottom scale\u{2019}s 0. Under the glass, B is on the bottom scale and C right above it."
        case .subtraction:
            return "Under the glass, B on the bottom scale sits right under A. The bottom scale\u{2019}s 0 then points at C."
        case .multiplication:
            return "On log scales a distance stands for a factor, so adding lengths multiplies. Read A above the bottom scale\u{2019}s 1. Under the glass, B is on the bottom scale and C right above it."
        case .square:
            return "The top scale has two decades in the length of one, so lengths there count double: a factor of A becomes a factor of A \u{00D7} A. Under the glass, A is on the bottom scale and C right above it."
        case .squareRoot:
            return "The top scale has two decades in the length of one. Under the glass, A is on the top scale and its square root C right below it, halfway in factors."
        case .cube:
            return "The top scale has three decades in the length of one, so lengths there count three times: a factor of A becomes a factor of A \u{00D7} A \u{00D7} A. Under the glass, A is on the bottom scale and C right above it."
        case .cubeRoot:
            return "The top scale has three decades in the length of one. Under the glass, A is on the top scale and its cube root C right below it, a third of the way in factors."
        case .exponential:
            return "The top scale counts decades along the log scale below it. Under the glass, A is on the top scale and C = 10\u{1D2C} right below it: A decades along from 1."
        case .sine:
            return "The top scale is a plain ruler in degrees. The bottom scale puts each sine under every angle that has it, so it swings back and forth. Under the glass, A is on the top scale and sin A right below it."
        case .cosine:
            return "The top scale is a plain ruler in degrees. The bottom scale puts each cosine under every angle that has it, so it swings back and forth. Under the glass, A is on the top scale and cos A right below it."
        case .tangent:
            return "The top scale is a plain ruler in degrees. The bottom scale puts each tangent under every angle that has it, climbing towards 90\u{00B0} and starting over. Under the glass, A is on the top scale and tan A right below it."
        case .naturalLogarithm:
            return "Like log A = C, but the top scale counts in powers of e: under the glass, A sits on the bottom scale and ln A right above it."
        case .naturalExponential:
            return "The top scale counts powers of e along the log scale below it. Under the glass, A is on the top scale and C = e\u{1D2C} right below it."
        case .power:
            return "The top scale is a log-log scale: a number sits at log(log x). Adding log B to it multiplies log A by B, which raises A to the power B. Read A above the bottom scale\u{2019}s 1; under the glass, B is on the bottom scale and C right above it."
        case .root:
            return "The power ruler read the other way. The root C sits on the log-log scale above the bottom scale\u{2019}s 1; under the glass, B is on the bottom scale and A right above it, so C to the power B is A."
        case .logBase:
            return "The power ruler read the other way. The base B sits on the log-log scale above the bottom scale\u{2019}s 1; under the glass, C is on the bottom scale and A right above it, so B to the power C is A."
        case .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent:
            return "The top scale is a plain ruler. The bottom scale puts each value under the number that gives it. Under the glass, A is on the top scale and " + operation.symbol + " A right below it."
        case .negation:
            return "The top scale is the bottom one running backwards. Under the glass, A is on the bottom scale and \u{2212}A right above it."
        case .degreesToRadians:
            return "Two plain scales: degrees below, radians above, stretched so 180\u{00B0} lines up with \u{03C0}. Under the glass, A is in degrees and C the same angle in radians."
        case .piTimes:
            return "Two plain scales, the top one stretched by \u{03C0}. Under the glass, A is on the bottom scale and \u{03C0} \u{00D7} A right above it."
        case .arcsine, .arccosine, .arctangent:
            return "The same scales as " + operation.forwardTitle + ", read upwards: under the glass, A is on the bottom scale and the angle C right above it, on the plain ruler in degrees."
        case .reciprocal:
            return "The top scale is the log scale turned around, with both 1s lined up. As far as A is to the right of 1 below, C is to the left of 1 above, so A \u{00D7} C = 1."
        case .logarithm:
            return "A log scale puts numbers where their logarithm says. The top scale measures that distance in decades, so under the glass A sits on the bottom scale and log A right above it."
        case .division:
            return "On log scales a distance stands for a factor, so taking away length divides. Under the glass, B on the bottom scale sits right under A. The bottom scale\u{2019}s 1 then points at C."
        }
    }

    var body: some View {
        div(.class("wrap mr-help")) {
            p(.class("mr-reading")) { reading }
            div(.class("mr-how")) {
                for item in items {
                    div {
                        h3 { item.title }
                        p { item.text }
                    }
                }
            }
        }
    }
}

extension Operation {
    /// For the inverse trig rulers: the ruler they read backwards.
    var forwardTitle: String {
        switch self {
        case .arcsine: return Operation.sine.title
        case .arccosine: return Operation.cosine.title
        default: return Operation.tangent.title
        }
    }
}
