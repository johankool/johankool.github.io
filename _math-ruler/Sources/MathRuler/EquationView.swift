import ElementaryUI
import RulerKit

enum Field: Hashable {
    case a, b, c
}

struct Draft {
    var field: Field
    var text: String
}

/// The big A + B = C under the ruler. Type in any of the three and the ruler follows.
@View
struct EquationView {
    @Binding var ruler: AdditionRuler
    var width: Double
    @FocusState var focus: Field?
    @State var draft: Draft? = nil

    func value(_ field: Field) -> Double {
        switch field {
        case .a: return ruler.a
        case .b: return ruler.b
        case .c: return ruler.c
        }
    }

    func text(_ field: Field) -> String {
        // Keep what's being typed while it still matches the ruler, or can't be read yet ("-").
        if let draft, draft.field == field {
            guard let typed = NumberFormat.parse(draft.text) else { return draft.text }
            if (typed - value(field)).magnitude < 1e-9 { return draft.text }
        }
        return NumberFormat.format(value(field))
    }

    func update(_ field: Field, _ text: String) {
        draft = Draft(field: field, text: text)
        guard let typed = NumberFormat.parse(text) else { return }
        var edited = ruler
        switch field {
        case .a: edited.setA(typed)
        case .b: edited.setB(typed)
        case .c: edited.setC(typed)
        }
        edited.reveal(width: width)
        ruler = edited
    }

    func binding(_ field: Field) -> Binding<String> {
        Binding(get: { text(field) }, set: { update(field, $0) })
    }

    var body: some View {
        div(.class("mr-equation")) {
            NumberField(name: "A", css: "mr-field mr-field-a", text: binding(.a), length: text(.a).utf8.count, focus: $focus, field: .a)
            span(.class("mr-op"), .custom(name: "aria-hidden", value: "true")) { "+" }
            NumberField(name: "B", css: "mr-field mr-field-b", text: binding(.b), length: text(.b).utf8.count, focus: $focus, field: .b)
            span(.class("mr-op"), .custom(name: "aria-hidden", value: "true")) { "=" }
            NumberField(name: "C", css: "mr-field mr-field-c", text: binding(.c), length: text(.c).utf8.count, focus: $focus, field: .c)
        }
        .onChange(of: focus) {
            if focus != draft?.field { draft = nil }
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
