import ElementaryUI
import RulerKit

struct Draft {
    var field: Field
    var text: String
}

/// The big equation under the ruler. Type in any of the three values and the ruler follows.
@View
struct EquationView {
    @Binding var ruler: SlideRule
    var width: Double
    @FocusState var focus: Field?
    @State var draft: Draft? = nil
    /// A typed value the scales can't show, like 0 or −2 on a log scale.
    @State var rejected: Field? = nil

    func text(_ field: Field) -> String {
        // Keep what's being typed while it still matches the ruler, or can't be read yet ("-").
        if let draft, draft.field == field {
            if rejected == field { return draft.text }
            guard let typed = NumberFormat.parse(draft.text) else { return draft.text }
            if (typed - ruler.value(field)).magnitude < 1e-9 { return draft.text }
        }
        return NumberFormat.format(ruler.value(field))
    }

    func update(_ field: Field, _ text: String) {
        draft = Draft(field: field, text: text)
        guard let typed = NumberFormat.parse(text) else {
            rejected = nil
            return
        }
        var edited = ruler
        guard edited.set(field, to: typed) else {
            rejected = field
            return
        }
        rejected = nil
        edited.reveal(width: width)
        ruler = edited
    }

    /// Flips the sign of the field being typed in. The decimal keypad on phones has no minus key.
    func flipSign() {
        guard let field = focus else { return }
        let bytes = Array(text(field).utf8)
        let rest: ArraySlice<UInt8>
        if bytes.first == UInt8(ascii: "-") || bytes.first == UInt8(ascii: "+") {
            rest = bytes.dropFirst()
        } else if bytes.starts(with: [0xE2, 0x88, 0x92]) {
            rest = bytes.dropFirst(3)
        } else {
            update(field, NumberFormat.minus + text(field))
            return
        }
        update(field, String(decoding: rest, as: UTF8.self))
    }

    func binding(_ field: Field) -> Binding<String> {
        Binding(get: { text(field) }, set: { update(field, $0) })
    }

    func field(_ field: Field) -> NumberField {
        NumberField(
            name: field.letter,
            css: "mr-field mr-field-" + field.key + (rejected == field ? " mr-field-rejected" : ""),
            text: binding(field),
            length: text(field).utf8.count,
            focus: $focus,
            field: field
        )
    }

    var trigName: String {
        switch ruler.operation {
        case .cosine: return "cosine of"
        case .tangent: return "tangent of"
        case .arcsine: return "the angle whose sine is"
        case .arccosine: return "the angle whose cosine is"
        case .arctangent: return "the angle whose tangent is"
        case .hyperbolicSine: return "hyperbolic sine of"
        case .hyperbolicCosine: return "hyperbolic cosine of"
        case .hyperbolicTangent: return "hyperbolic tangent of"
        default: return "sine of"
        }
    }

    /// Why a typed value doesn't fit, for the one that was rejected.
    var hint: String? {
        guard let rejected else { return nil }
        let op = ruler.operation
        if (rejected == .c && op.isLogarithm) || (rejected == .a && op.isExponential) {
            return "That\u{2019}s beyond the ruler: it reaches from 10\u{207B}\u{00B9}\u{00B2} to 10\u{00B9}\u{00B2}."
        }
        if rejected == .a && (op == .arcsine || op == .arccosine) {
            return "A sine or cosine only goes from \u{2212}1 to 1, so no angle has that one."
        }
        if rejected == .c && (op == .sine || op == .cosine) {
            return "A sine or cosine only goes from \u{2212}1 to 1, so no angle gives that."
        }
        if rejected == .c && op == .hyperbolicTangent { return "tanh stays between \u{2212}1 and 1, never quite reaching them." }
        if rejected == .c && op == .hyperbolicCosine { return "cosh is never below 1." }
        if op == .power || op == .root {
            return "The log-log scales hold numbers from 10\u{207B}\u{00B3}\u{2070}\u{2070} to 10\u{00B3}\u{2070}\u{2070}, all but 1: A and C have to be on the same side of 1, and B above 0."
        }
        if op == .logBase {
            return "The log-log scales hold numbers from 10\u{207B}\u{00B3}\u{2070}\u{2070} to 10\u{00B3}\u{2070}\u{2070}, all but 1: A and B have to be on the same side of 1, and C above 0."
        }
        if op.scale == .linear { return "That\u{2019}s beyond the ruler." }
        return "A log scale only holds numbers above 0, so that one doesn\u{2019}t fit."
    }

    /// The unit written after C, if any.
    var resultUnit: String? {
        if ruler.operation.isInverseTrig { return "\u{00B0}" }
        if ruler.operation == .degreesToRadians { return "rad" }
        return nil
    }

    var body: some View {
        div(.class("mr-equation")) {
            switch ruler.operation {
            case .square, .cube:
                span(.class("mr-power")) {
                    field(.a)
                    sup(.class("mr-exponent"), .custom(name: "aria-label", value: ruler.operation == .cube ? "cubed" : "squared")) {
                        ruler.operation == .cube ? "3" : "2"
                    }
                }
            case .exponential, .naturalExponential:
                // 10 (or e) with A raised as its exponent, still a full input.
                span(.class("mr-exp")) {
                    span(.class("mr-base"), .custom(name: "aria-label", value: ruler.operation == .exponential ? "10 to the power" : "e to the power")) {
                        ruler.operation == .exponential ? "10" : "e"
                    }
                    span(.class("mr-exp-field")) { field(.a) }
                }
            case .power:
                // A with B raised as its exponent.
                span(.class("mr-exp")) {
                    field(.a)
                    span(.class("mr-exp-field mr-exp-of-field"), .custom(name: "aria-label", value: "to the power")) { field(.b) }
                }
            case .logBase:
                // log with B as a small, lowered base, then A.
                span(.class("mr-root")) {
                    span(.class("mr-function"), .custom(name: "aria-label", value: "logarithm base")) { "log" }
                    span(.class("mr-sub-field")) { field(.b) }
                    field(.a)
                }
            case .root:
                // The B small and raised in the crook of the root sign, then A.
                span(.class("mr-root")) {
                    span(.class("mr-root-index"), .custom(name: "aria-label", value: "root number")) { field(.b) }
                    span(.class("mr-radical"), .custom(name: "aria-label", value: "root of")) { "\u{221A}" }
                    field(.a)
                }
            case .naturalLogarithm, .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent:
                span(.class("mr-root")) {
                    span(.class("mr-function"), .custom(name: "aria-label", value: ruler.operation == .naturalLogarithm ? "natural logarithm of" : trigName)) {
                        ruler.operation.symbol
                    }
                    field(.a)
                }
            case .negation:
                span(.class("mr-root")) {
                    span(.class("mr-radical"), .custom(name: "aria-label", value: "minus")) { "\u{2212}" }
                    field(.a)
                }
            case .degreesToRadians:
                span(.class("mr-root")) {
                    field(.a)
                    span(.class("mr-degree"), .custom(name: "aria-label", value: "degrees")) { "\u{00B0}" }
                }
            case .piTimes:
                span(.class("mr-base"), .custom(name: "aria-label", value: "pi")) { "\u{03C0}" }
                span(.class("mr-op"), .custom(name: "aria-hidden", value: "true")) { "\u{00D7}" }
                field(.a)
            case .reciprocal:
                // 1 over A: the 1 is a fixed number, not an input.
                span(.class("mr-base mr-one"), .custom(name: "aria-label", value: "1 divided by")) { "1" }
                span(.class("mr-op"), .custom(name: "aria-hidden", value: "true")) { "/" }
                field(.a)
            case .arcsine, .arccosine, .arctangent:
                span(.class("mr-root")) {
                    span(.class("mr-function"), .custom(name: "aria-label", value: trigName)) { ruler.operation.symbol }
                    field(.a)
                }
            case .sine, .cosine, .tangent:
                span(.class("mr-root")) {
                    span(.class("mr-function"), .custom(name: "aria-label", value: trigName)) { ruler.operation.symbol }
                    field(.a)
                    span(.class("mr-degree"), .custom(name: "aria-label", value: "degrees")) { "\u{00B0}" }
                }
            case .logarithm:
                span(.class("mr-root")) {
                    span(.class("mr-function"), .custom(name: "aria-label", value: "logarithm of")) { "log" }
                    field(.a)
                }
            case .squareRoot, .cubeRoot:
                span(.class("mr-root")) {
                    span(.class("mr-radical"), .custom(name: "aria-label", value: ruler.operation == .cubeRoot ? "cube root of" : "square root of")) {
                        ruler.operation.symbol
                    }
                    field(.a)
                }
            default:
                field(.a)
                span(.class("mr-op"), .custom(name: "aria-hidden", value: "true")) { ruler.operation.symbol }
                field(.b)
            }
            span(.class("mr-op"), .custom(name: "aria-hidden", value: "true")) { "=" }
            if let unit = resultUnit {
                // The value with its unit, kept together: an angle's degree sign, or rad.
                span(.class("mr-root")) {
                    field(.c)
                    span(.class(NumberFormat.same(unit, "rad") ? "mr-unit" : "mr-degree"),
                         .custom(name: "aria-label", value: NumberFormat.same(unit, "rad") ? "radians" : "degrees")) { unit }
                }
            } else {
                field(.c)
            }
        }
        .onChange(of: focus) {
            if focus != draft?.field {
                draft = nil
                rejected = nil
            }
        }
        if focus != nil {
            // Pressing it keeps the field focused (the page stops the mousedown), so the keypad stays up.
            div(.class("mr-keys")) {
                button(.class("mr-sign"), .type(.button), .custom(name: "aria-label", value: "Change sign")) { "\u{00B1}" }
                    .onClick { flipSign() }
            }
        }
        p(.class("mr-hint"), .custom(name: "aria-live", value: "polite")) {
            if let hint { hint }
        }
    }
}

@View
struct NumberField {
    var name: String
    var css: String
    var text: Binding<String>
    var length: Int
    var focus: FocusState<Field?>.Binding
    var field: Field

    var body: some View {
        label(.class(css)) {
            span(.class("mr-field-name")) { name }
            input(
                .type(.text),
                .custom(name: "inputmode", value: "decimal"),
                .custom(name: "autocomplete", value: "off"),
                .custom(name: "spellcheck", value: "false"),
                .custom(name: "size", value: String(max(1, length))),
                .custom(name: "aria-label", value: name)
            )
            .bindValue(text)
            .focused(focus, equals: field)
        }
    }
}
