import ElementaryUI
import RulerKit

struct Drag: Equatable {
    var handle: AdditionRuler.Handle
    var pointerId: Int
    var startX: Double
    var start: AdditionRuler
}

@View
struct AdditionRulerView {
    @Binding var ruler: AdditionRuler
    var width: Double
    @State var drag: Drag? = nil

    // MARK: Pointer and keyboard

    func begin(_ handle: AdditionRuler.Handle, _ event: PointerEvent) {
        guard event.isPrimaryButton else { return }
        event.stopPropagation()
        event.capture()
        drag = Drag(handle: handle, pointerId: event.pointerId, startX: event.clientX, start: ruler)
    }

    func move(_ event: PointerEvent) {
        guard let drag, drag.pointerId == event.pointerId else { return }
        ruler = AdditionRuler.dragging(drag.handle, from: drag.start, by: event.clientX - drag.startX)
    }

    func end(_ event: PointerEvent) {
        guard let current = drag, current.pointerId == event.pointerId else { return }
        drag = nil
    }

    func key(_ handle: AdditionRuler.Handle, _ event: KeyEvent) {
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
        let chunk = ruler.labelStep.value * 5
        return ((range.0 / chunk).rounded(.down) * chunk, (range.1 / chunk).rounded(.up) * chunk)
    }

    var dragging: String { drag == nil ? "" : " mr-dragging" }

    var body: some View {
        let top = tickRange(ruler.topRange(width: width))
        let bottom = tickRange(ruler.bottomRange(width: width))
        let digits = 6
        let a = NumberFormat.format(ruler.a, maxFractionDigits: digits)
        let b = NumberFormat.format(ruler.b, maxFractionDigits: digits)
        let c = NumberFormat.format(ruler.c, maxFractionDigits: digits)

        div(.class("mr-stage" + dragging)) {
            div(.class("mr-ruler")) {
                div(.class("mr-row mr-readouts")) {
                    // A is read on the top scale, right above the bottom scale's zero.
                    span(.class("mr-pin mr-pin-a")) {
                        span(.class("mr-chip mr-chip-a")) { "A = " + a }
                    }
                    .offset(x: ruler.bottomZeroX)
                }

                div(
                    .class("mr-scale mr-top"),
                    .tabindex(0),
                    .role("slider"),
                    .custom(name: "aria-label", value: "Top scale"),
                    .custom(name: "aria-valuenow", value: NumberFormat.ascii(a)),
                    .custom(name: "aria-valuetext", value: "A is \(a), C is \(c)")
                ) {
                    div(.class("mr-ticks")) {
                        ScaleTicks(lower: top.0, upper: top.1, pxPerUnit: ruler.pxPerUnit)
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
                    .custom(name: "aria-valuenow", value: NumberFormat.ascii(a)),
                    .custom(name: "aria-valuetext", value: "A is \(a), B is \(b)")
                ) {
                    div(.class("mr-ticks")) {
                        ScaleTicks(lower: bottom.0, upper: bottom.1, pxPerUnit: ruler.pxPerUnit)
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
                    .custom(name: "aria-label", value: "Hairline"),
                    .custom(name: "aria-valuenow", value: NumberFormat.ascii(b)),
                    .custom(name: "aria-valuetext", value: "B is \(b), C is \(c)")
                ) {
                    // C on the top scale, B on the bottom scale, both under the hairline.
                    span(.class("mr-pin mr-pin-c")) {
                        span(.class("mr-chip mr-chip-c")) { "C = " + c }
                    }
                    span(.class("mr-pin mr-pin-b")) {
                        span(.class("mr-chip mr-chip-b")) { "B = " + b }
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
                button(.class("mr-tool mr-tool-wide")) { "Show A, B and C" }
                    .onClick { showAll() }
                button(.class("mr-tool"), .custom(name: "aria-label", value: "Zoom in")) { "+" }
                    .onClick { zoom(2) }
            }
        }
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

    var body: some View {
        ForEach(LinearScale.ticks(from: lower, to: upper, pxPerUnit: pxPerUnit), id: { $0.index }) { tick in
            div(.class(tick.cssClass), .style(["left": px(tick.x)])) {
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
