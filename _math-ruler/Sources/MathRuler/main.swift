import ElementaryUI
import RulerKit

// Write decimals the way the visitor's system does.
if let separator = Browser.decimalSeparator {
    NumberFormat.decimalSeparator = separator
}

Application(MathRulerApp()).mount(in: "#math-ruler")
