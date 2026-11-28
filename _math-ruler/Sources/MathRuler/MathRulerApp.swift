import ElementaryUI
import RulerKit

@View
struct MathRulerApp {
    @State var ruler = AdditionRuler()
    @State var width: Double = Browser.innerWidth

    var body: some View {
        div(.class("mr-app")) {
            AdditionRulerView(ruler: $ruler, width: width)
            EquationView(ruler: $ruler, width: width)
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
