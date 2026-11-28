import ElementaryUI
import RulerKit

struct Drag: Equatable {
    var handle: SlideRule.Handle
    var pointerId: Int
    var startX: Double
    var start: SlideRule
}

@View
struct SlideRuleView {
    @Binding var ruler: SlideRule
    var width: Double
    @State var drag: Drag? = nil

    // MARK: Pointer and keyboard

    func begin(_ handle: SlideRule.Handle, _ event: PointerEvent) {
        guard event.isPrimaryButton else { return }
        event.stopPropagation()
        event.capture()
        drag = Drag(handle: handle, pointerId: event.pointerId, startX: event.clientX, start: ruler)
    }

    func move(_ event: PointerEvent) {
        guard let drag, drag.pointerId == event.pointerId else { return }
        ruler = SlideRule.dragging(drag.handle, from: drag.start, by: event.clientX - drag.startX)
    }

    func end(_ event: PointerEvent) {
        guard let current = drag, current.pointerId == event.pointerId else { return }
        drag = nil
    }

    func key(_ handle: SlideRule.Handle, _ event: KeyEvent) {
        let key = event.key
        let direction: Double
        if NumberFormat.same(key, "ArrowRight") || NumberFormat.same(key, "ArrowUp") {
            direction = 1
        } else if NumberFormat.same(key, "ArrowLeft") || NumberFormat.same(key, "ArrowDown") {
            direction = -1
        } else {
            return
        }
        event.preventDefault()
        var nudged = ruler
        // Moving the top scale right makes A smaller; every other handle follows the arrow.
        nudged.nudge(handle, direction: handle == .top ? -direction : direction, large: event.shiftKey)
        ruler = nudged
    }

    func wheel(_ event: WheelEvent) {
        if event.ctrlKey {
            event.preventDefault()
            var zoomed = ruler
            zoomed.zoom(by: zoomFactor(-event.deltaY / 100), at: event.clientX)
            ruler = zoomed
        } else if event.deltaX.magnitude > event.deltaY.magnitude {
            event.preventDefault()
            var panned = ruler
            panned.origin += event.deltaX / panned.pxPerUnit
            ruler = panned
        }
    }

    func zoom(_ factor: Double) {
        var zoomed = ruler
        zoomed.zoom(by: factor, at: width / 2)
        ruler = zoomed
    }

    func showAll() {
        var revealed = ruler
        revealed.reveal(width: width, force: true)
        ruler = revealed
    }

    // MARK: Ticks

    /// The value range to draw ticks for, rounded outwards so the tick list only changes when
    /// a scale has slid a good distance.
    func tickRange(_ range: (Double, Double)) -> (Double, Double) {
        let chunk = ruler.tickChunk
        return ((range.0 / chunk).rounded(.down) * chunk, (range.1 / chunk).rounded(.up) * chunk)
    }

    var dragging: String { drag == nil ? "" : " mr-dragging" }

    var body: some View {
        // The top scale has its own units: two decades per length for A² and √A.
        let topScale = ruler.topScaleRange(width: width)
        let top = tickRange((topScale.lower, topScale.upper))
        let bottom = tickRange(ruler.bottomRange(width: width))
        let a = ruler.formatted(.a)
        let b = ruler.formatted(.b)
        let c = ruler.formatted(.c)
        let summary = ruler.operation.written(a: a, b: b, c: c)
        let hairlineTop = ruler.hairlineTopField
        let hairlineBottom = ruler.hairlineBottomField
        let scalesValue = NumberFormat.ascii(ruler.formatted(ruler.indexField ?? hairlineBottom))
        let showAllLabel = ruler.operation.isUnary ? "Show A and C" : "Show A, B and C"

        div(.class("mr-stage" + dragging)) {
            div(.class("mr-ruler")) {
                div(.class("mr-row mr-readouts")) {
                    // Read on the top scale, right above the bottom scale's index: A when adding or
                    // multiplying, C when subtracting or dividing. A² and √A have none.
                    if let indexField = ruler.indexField {
                        span(.class("mr-pin mr-pin-zero mr-guide-" + indexField.key)) {
                            span(.class("mr-chip mr-chip-" + indexField.key)) { indexField.letter + " = " + ruler.shown(indexField) }
                        }
                        .offset(x: ruler.bottomZeroX)
                    }
                }

                div(
                    .class("mr-scale mr-top" + (ruler.operation.isLogLog && ruler.belowOne ? " mr-below-one" : "")),
                    .tabindex(0),
                    .role("slider"),
                    .custom(name: "aria-label", value: "Top scale"),
                    .custom(name: "aria-valuenow", value: scalesValue),
                    .custom(name: "aria-valuetext", value: summary)
                ) {
                    div(.class("mr-ticks")) {
                        // The angles an inverse trig ruler answers with.
                        if let range = ruler.operation.principalRange {
                            span(
                                .class("mr-principal"),
                                .style(["left": px(range.lowerBound * ruler.pxPerUnit), "width": px((range.upperBound - range.lowerBound) * ruler.pxPerUnit)])
                            ) {}
                        }
                        ScaleTicks(lower: top.0, upper: top.1, pxPerUnit: topScale.pxPerUnit, marks: ruler.operation.topMarks, mirrored: topScale.mirrored, belowOne: ruler.belowOne)
                    }
                    .offset(x: ruler.topZeroX)
                }
                .onPointerDown { begin(.top, $0) }
                .onPointerMove { move($0) }
                .onPointerUp { end($0) }
                .onPointerCancel { end($0) }
                .onKey { key(.top, $0) }

                div(
                    .class("mr-scale mr-bottom"),
                    .tabindex(0),
                    .role("slider"),
                    .custom(name: "aria-label", value: "Bottom scale"),
                    .custom(name: "aria-valuenow", value: scalesValue),
                    .custom(name: "aria-valuetext", value: summary)
                ) {
                    div(.class("mr-ticks")) {
                        ScaleTicks(lower: bottom.0, upper: bottom.1, pxPerUnit: ruler.pxPerUnit, marks: ruler.operation.bottomMarks)
                    }
                    .offset(x: ruler.bottomZeroX)
                }
                .onPointerDown { begin(.bottom, $0) }
                .onPointerMove { move($0) }
                .onPointerUp { end($0) }
                .onPointerCancel { end($0) }
                .onKey { key(.bottom, $0) }

                div(
                    .class("mr-row mr-frame"),
                    .tabindex(0),
                    .role("slider"),
                    .custom(name: "aria-label", value: "Move both scales"),
                    .custom(name: "aria-valuenow", value: "0"),
                    .custom(name: "aria-valuetext", value: "Moves the view")
                ) {
                    span(.class("mr-grip")) { "Drag here to move everything" }
                }
                .onPointerDown { begin(.all, $0) }
                .onPointerMove { move($0) }
                .onPointerUp { end($0) }
                .onPointerCancel { end($0) }
                .onKey { key(.all, $0) }

                div(
                    .class("mr-hairline"),
                    .tabindex(0),
                    .role("slider"),
                    .custom(name: "aria-label", value: "Glass with hairline"),
                    .custom(name: "aria-valuenow", value: NumberFormat.ascii(ruler.formatted(hairlineBottom))),
                    .custom(name: "aria-valuetext", value: summary)
                ) {
                    // Under the hairline: C (adding) or A (subtracting) on top, B on the bottom scale.
                    // For A² it's C over A, for √A it's A over C.
                    span(.class("mr-pin mr-pin-top")) {
                        span(.class("mr-chip mr-chip-" + hairlineTop.key)) { hairlineTop.letter + " = " + ruler.shown(hairlineTop) }
                    }
                    span(.class("mr-pin mr-pin-bottom")) {
                        span(.class("mr-chip mr-chip-" + hairlineBottom.key)) { hairlineBottom.letter + " = " + ruler.shown(hairlineBottom) }
                    }
                }
                .offset(x: ruler.hairlineX)
                .onPointerDown { begin(.hairline, $0) }
                .onPointerMove { move($0) }
                .onPointerUp { end($0) }
                .onPointerCancel { end($0) }
                .onKey { key(.hairline, $0) }
            }
            .onWheel { wheel($0) }

            div(.class("mr-tools")) {
                button(.class("mr-tool"), .custom(name: "aria-label", value: "Zoom out")) { "−" }
                    .onClick { zoom(0.5) }
                button(.class("mr-tool mr-tool-wide")) { showAllLabel }
                    .onClick { showAll() }
                button(.class("mr-tool"), .custom(name: "aria-label", value: "Zoom in")) { "+" }
                    .onClick { zoom(2) }
                // The log-log rulers have a second top scale for numbers below 1.
                if ruler.operation.isLogLog {
                    button(.class("mr-tool mr-tool-wide mr-tool-branch"), .custom(name: "aria-pressed", value: ruler.belowOne ? "true" : "false")) {
                        ruler.belowOne ? "Numbers above 1" : "Numbers below 1"
                    }
                    .onClick {
                        var flipped = ruler
                        flipped.flipBranch()
                        ruler = flipped
                    }
                }
            }
        }
    }
}

extension Field {
    var letter: String {
        switch self {
        case .a: return "A"
        case .b: return "B"
        case .c: return "C"
        }
    }

    /// Lowercase letter for CSS class names.
    var key: String {
        switch self {
        case .a: return "a"
        case .b: return "b"
        case .c: return "c"
        }
    }
}

extension SlideRule {
    func formatted(_ field: Field) -> String { NumberFormat.format(value(field)) }

    /// The value with its unit, for the chips: angles get a degree sign.
    func shown(_ field: Field) -> String {
        field == operation.angleField ? formatted(field) + "\u{00B0}" : formatted(field)
    }
}

/// e^x without Foundation, good enough for wheel zooming.
func zoomFactor(_ x: Double) -> Double {
    let clamped = min(max(x, -1), 1)
    var term = 1.0
    var sum = 1.0
    for n in 1...12 {
        term *= clamped / Double(n)
        sum += term
    }
    return sum
}

@View
struct ScaleTicks {
    var lower: Double
    var upper: Double
    var pxPerUnit: Double
    var marks: ScaleMarks
    /// For a scale that runs backwards: ticks drawn to the left of the index instead.
    var mirrored: Bool = false
    /// For a log-log scale: the LL0 marks, for numbers below 1.
    var belowOne: Bool = false

    var ticks: [Tick] {
        switch marks {
        case .linear: return LinearScale.ticks(from: lower, to: upper, pxPerUnit: pxPerUnit)
        case .logarithmic: return LogScale.ticks(from: lower, to: upper, pxPerDecade: pxPerUnit)
        case .degrees: return AngleScale.ticks(from: lower, to: upper, pxPerDegree: pxPerUnit)
        case let .trig(function): return TrigScale.ticks(function, from: lower, to: upper, pxPerDegree: pxPerUnit)
        case .logLog: return LogLogScale.ticks(from: lower, to: upper, pxPerDecade: pxPerUnit, belowOne: belowOne)
        case let .hyperbolic(function): return HyperbolicScale.ticks(function, from: lower, to: upper, pxPerUnit: pxPerUnit)
        }
    }

    var body: some View {
        ForEach(ticks, id: { $0.index }) { tick in
            div(.class(tick.cssClass), .style(["left": px(mirrored ? -tick.x : tick.x)])) {
                if let label = tick.label {
                    span(.class("mr-label")) { label }
                }
            }
        }
    }
}

extension Tick {
    var cssClass: String {
        let kind: String
        switch self.kind {
        case .major: kind = "mr-tick mr-major"
        case .half: kind = "mr-tick mr-half"
        case .minor: kind = "mr-tick"
        }
        return isZero ? kind + " mr-zero" : kind
    }
}
