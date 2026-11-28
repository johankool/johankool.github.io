import ElementaryUI
import JavaScriptKit
import RulerKit

// ElementaryUI has mouse events but no pointer or wheel events yet. Its public event hook
// lets us add them, with the raw JS event at hand for pointer capture and preventDefault.

struct PointerEvent: _TypedDOMEvent {
    let raw: JSObject
    init?(__jsObject raw: JSObject) { self.raw = raw }

    var pointerId: Int { Int(raw["pointerId"].number ?? 0) }
    var clientX: Double { raw["clientX"].number ?? 0 }
    var isPrimaryButton: Bool { (raw["button"].number ?? 0) == 0 }

    /// Keeps the following moves coming to this element, even when the pointer leaves it.
    func capture() {
        guard let target = raw["currentTarget"].object else { return }
        _ = target.setPointerCapture!(pointerId)
    }

    func preventDefault() { _ = raw.preventDefault!() }
    func stopPropagation() { _ = raw.stopPropagation!() }
}

struct WheelEvent: _TypedDOMEvent {
    let raw: JSObject
    init?(__jsObject raw: JSObject) { self.raw = raw }

    var deltaX: Double { raw["deltaX"].number ?? 0 }
    var deltaY: Double { raw["deltaY"].number ?? 0 }
    var clientX: Double { raw["clientX"].number ?? 0 }
    /// Trackpad pinches arrive as wheel events with the control key set.
    var ctrlKey: Bool { raw["ctrlKey"].boolean ?? false }
    func preventDefault() { _ = raw.preventDefault!() }
}

struct KeyEvent: _TypedDOMEvent {
    let raw: JSObject
    init?(__jsObject raw: JSObject) { self.raw = raw }

    var key: String { raw["key"].string ?? "" }
    var shiftKey: Bool { raw["shiftKey"].boolean ?? false }
    func preventDefault() { _ = raw.preventDefault!() }
}

enum PointerDown: _DOMEventHandlerConfig { static var name = "pointerdown"; typealias Event = PointerEvent }
enum PointerMove: _DOMEventHandlerConfig { static var name = "pointermove"; typealias Event = PointerEvent }
enum PointerUp: _DOMEventHandlerConfig { static var name = "pointerup"; typealias Event = PointerEvent }
enum PointerCancel: _DOMEventHandlerConfig { static var name = "pointercancel"; typealias Event = PointerEvent }
enum Wheel: _DOMEventHandlerConfig { static var name = "wheel"; typealias Event = WheelEvent }
enum KeyDown: _DOMEventHandlerConfig { static var name = "keydown"; typealias Event = KeyEvent }

extension View {
    func onPointerDown(_ handler: @escaping (PointerEvent) -> Void) -> some View<Tag> { _onEvent(PointerDown.self, handler: handler) }
    func onPointerMove(_ handler: @escaping (PointerEvent) -> Void) -> some View<Tag> { _onEvent(PointerMove.self, handler: handler) }
    func onPointerUp(_ handler: @escaping (PointerEvent) -> Void) -> some View<Tag> { _onEvent(PointerUp.self, handler: handler) }
    func onPointerCancel(_ handler: @escaping (PointerEvent) -> Void) -> some View<Tag> { _onEvent(PointerCancel.self, handler: handler) }
    func onWheel(_ handler: @escaping (WheelEvent) -> Void) -> some View<Tag> { _onEvent(Wheel.self, handler: handler) }
    func onKey(_ handler: @escaping (KeyEvent) -> Void) -> some View<Tag> { _onEvent(KeyDown.self, handler: handler) }
}

enum Browser {
    static var innerWidth: Double { JSObject.global["innerWidth"].number ?? 1024 }

    /// The decimal separator of the visitor's locale, from `Intl.NumberFormat`: whatever sits
    /// between the digits of 1.5 (".", ",", "٫", …).
    static var decimalSeparator: String? {
        guard let intl = JSObject.global["Intl"].object,
              let constructor = intl["NumberFormat"].function
        else { return nil }
        let formatter = constructor.new()
        guard let formatted = formatter.format!(1.5).string else { return nil }
        let scalars = Array(formatted.unicodeScalars)
        guard scalars.count >= 3 else { return nil }
        var separator = ""
        separator.unicodeScalars.append(contentsOf: scalars[1..<(scalars.count - 1)])
        return separator.isEmpty ? nil : separator
    }

    /// Takes focus off whatever has it. Call before removing a focused element: ElementaryUI
    /// releases an element's focus listener before taking it out of the page, and the blur that
    /// removal causes would otherwise call the released listener.
    static func blurActiveElement() {
        guard let document = JSObject.global["document"].object,
              let active = document["activeElement"].object,
              active["blur"].function != nil
        else { return }
        _ = active.blur!()
    }
}

extension Browser {
    /// Calls `callback` with the window's width whenever it changes. The page never removes
    /// the ruler, so the listener lives as long as the page.
    static func observeWidth(_ callback: @escaping (Double) -> Void) {
        let listener = JSClosure { _ in
            callback(innerWidth)
            return .undefined
        }
        _ = JSObject.global.addEventListener!("resize", listener)
    }
}

/// Pixels with two decimals, for inline styles.
func px(_ value: Double) -> String {
    NumberFormat.ascii(NumberFormat.format(value, maxFractionDigits: 2, separator: "."), separator: ".") + "px"
}
