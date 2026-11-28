import ElementaryUI
import RulerKit

@View
struct MathRulerApp {
    @State var ruler = SlideRule()
    @State var width: Double = Browser.innerWidth
    /// The operation someone picked, while they choose what to keep.
    @State var switching: Operation? = nil

    func pick(_ operation: Operation) {
        guard operation != ruler.operation else { return }
        switching = operation
    }

    func finishSwitch(_ keep: SlideRule.Keep?) {
        Browser.blurActiveElement()
        if let keep, let target = switching, var switched = ruler.switched(to: target, keeping: keep) {
            // A new kind of scale starts from its own zoom, so bring everything into view.
            switched.reveal(width: width, force: switched.scale != ruler.scale)
            ruler = switched
        }
        switching = nil
    }

    var body: some View {
        div(.class("mr-app")) {
            RulerPicker(current: ruler.operation, pick: pick)
            SlideRuleView(ruler: $ruler, width: width)
            EquationView(ruler: $ruler, width: width)
            HowItWorks(operation: ruler.operation)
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

/// The rulers there are, with the current one highlighted. Sits in the hero's colour band.
@View
struct RulerPicker {
    var current: Operation
    var pick: (Operation) -> Void

    var body: some View {
        nav(.class("mr-picker"), .custom(name: "aria-label", value: "Rulers")) {
            ul(.class("mr-picker-list")) {
                ForEach(Operation.allCases, id: { $0 }) { operation in
                    PickButton(operation: operation, isCurrent: operation == current, pick: pick)
                }
                li {
                    span(.class("mr-pick mr-pick-soon")) { "More to come" }
                }
            }
        }
    }
}

@View
struct PickButton {
    var operation: Operation
    var isCurrent: Bool
    var pick: (Operation) -> Void

    var body: some View {
        li {
            button(
                .class(isCurrent ? "mr-pick mr-pick-current" : "mr-pick"),
                .custom(name: "aria-pressed", value: isCurrent ? "true" : "false")
            ) {
                operation.title
            }
            .onClick { pick(operation) }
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
        }
    }

    func equation(_ rule: SlideRule) -> String {
        // A negative second number goes in brackets: 3 − (−4), not 3 − −4.
        let b = NumberFormat.format(rule.b)
        let operand = rule.b < 0 ? "(" + b + ")" : b
        return rule.operation.written(a: NumberFormat.format(rule.a), b: operand, c: NumberFormat.format(rule.c))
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
                                span(.class("mr-option-note")) { "Needs numbers above 0" }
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
