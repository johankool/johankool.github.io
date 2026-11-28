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
            field(.c)
        }
        .onChange(of: focus) {
            if focus != draft?.field {
                draft = nil
                rejected = nil
            }
        }
        p(.class("mr-hint"), .custom(name: "aria-live", value: "polite")) {
            if rejected != nil {
                "A log scale only holds numbers above 0, so that one doesn\u{2019}t fit."
            }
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
                .custom(name: "inputmode", value: "text"),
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
