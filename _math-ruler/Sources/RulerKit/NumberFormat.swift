/// Number formatting without Foundation, which Embedded Swift doesn't have.
///
/// Everything works on UTF-8 bytes: grapheme and normalisation tables would add a lot of
/// weight to the WebAssembly binary, and numbers don't need them.
public enum NumberFormat {
    /// The minus sign used for display (U+2212).
    public static let minus = "\u{2212}"
    static let minusBytes: [UInt8] = [0xE2, 0x88, 0x92]

    /// The decimal separator used for display, like "." or ",". The page sets it once at start
    /// from the visitor's locale; machine-readable output (CSS, ARIA) always uses ".".
    nonisolated(unsafe) public static var decimalSeparator: String = "."

    /// `units × 10^exponent`, written exactly.
    public static func decimal(units: Int64, exponent: Int, separator: String = decimalSeparator) -> String {
        if units == 0 { return "0" }
        var digits: [UInt8] = []
        var rest = units.magnitude
        while rest > 0 {
            digits.append(UInt8(ascii: "0") + UInt8(rest % 10))
            rest /= 10
        }
        digits.reverse()

        var out: [UInt8] = units < 0 ? minusBytes : []
        if exponent >= 0 {
            out += digits
            out += [UInt8](repeating: UInt8(ascii: "0"), count: exponent)
        } else {
            let places = -exponent
            if digits.count <= places {
                digits = [UInt8](repeating: UInt8(ascii: "0"), count: places - digits.count + 1) + digits
            }
            let split = digits.count - places
            var fraction = Array(digits[split...])
            while fraction.last == UInt8(ascii: "0") { fraction.removeLast() }
            out += digits[..<split]
            if !fraction.isEmpty {
                out += Array(separator.utf8)
                out += fraction
            }
        }
        return String(decoding: out, as: UTF8.self)
    }

    /// `x` rounded to at most `maxFractionDigits` decimals, trailing zeros dropped.
    public static func format(_ x: Double, maxFractionDigits: Int = 6, separator: String = decimalSeparator) -> String {
        if x.isInfinite { return x < 0 ? minus + "\u{221E}" : "\u{221E}" }
        guard x.isFinite else { return "–" }
        // Huge numbers (powers reach 10^300) in scientific form: 4,62324 × 10⁴⁸.
        if x.magnitude >= 1e15 {
            var e = decade(log10(x.magnitude))
            var units = (x / power10(e) * 100_000).rounded()
            if units.magnitude >= 1_000_000 { e += 1; units = (x / power10(e) * 100_000).rounded() }
            return decimal(units: Int64(units), exponent: -5, separator: separator) + " \u{00D7} 10" + LogScale.superscript(e)
        }
        let scaled = (x * power10(maxFractionDigits)).rounded()
        guard scaled.magnitude < 9.0e18 else {
            // Too large for the fixed-point route: whole numbers only.
            let whole = x.rounded()
            return whole.magnitude < 9.0e18 ? decimal(units: Int64(whole), exponent: 0) : (x < 0 ? minus + "∞" : "∞")
        }
        return decimal(units: Int64(scaled), exponent: -maxFractionDigits, separator: separator)
    }

    /// Parses what someone typed: an optional sign (`-`, `−` or `+`), digits, and one decimal
    /// separator: `.`, `,` or the locale's own. Spaces are ignored. "∞", with a sign or not, is infinity.
    public static func parse(_ text: String, separator: String = decimalSeparator) -> Double? {
        var units: Int64 = 0
        var places = 0
        var sawDigit = false
        var sawSeparator = false
        var sawSign = false
        var negative = false
        var infinite = false
        let localSeparator = separator.unicodeScalars.first?.value ?? 0x2E
        for scalar in text.unicodeScalars {
            if scalar.value == localSeparator, localSeparator != 0x2E, localSeparator != 0x2C {
                guard !sawSeparator else { return nil }
                sawSeparator = true
                continue
            }
            switch scalar.value {
            case 0x20, 0xA0, 0x2009, 0x202F, 0x5F: // spaces, underscore
                continue
            case 0x2D, 0x2212, 0x2B: // -, −, +
                guard !sawDigit, !sawSeparator, !sawSign else { return nil }
                sawSign = true
                negative = scalar.value != 0x2B
            case 0x2E, 0x2C: // . ,
                guard !sawSeparator else { return nil }
                sawSeparator = true
            case 0x221E: // ∞
                guard !sawDigit, !sawSeparator, !infinite else { return nil }
                infinite = true
            case 0x30...0x39:
                guard !infinite, units < 100_000_000_000_000 else { return nil }
                units = units * 10 + Int64(scalar.value - 0x30)
                sawDigit = true
                if sawSeparator { places += 1 }
            default:
                return nil
            }
        }
        if infinite { return negative ? -.infinity : .infinity }
        guard sawDigit else { return nil }
        let value = Double(units) / power10(places)
        return negative ? -value : value
    }

    /// Turns a displayed number into a machine-readable one, for CSS and ARIA values: an ASCII
    /// hyphen for the minus, and "." for the decimal separator.
    public static func ascii(_ text: String, separator: String = decimalSeparator) -> String {
        let separatorScalar = separator.unicodeScalars.first?.value ?? 0x2E
        var out: [UInt8] = []
        for scalar in text.unicodeScalars {
            if scalar.value == 0x2212 {
                out.append(UInt8(ascii: "-"))
            } else if scalar.value == separatorScalar {
                out.append(UInt8(ascii: "."))
            } else {
                out += Array(String(scalar).utf8)
            }
        }
        return String(decoding: out, as: UTF8.self)
    }

    /// Byte-wise equality, which needs no Unicode tables.
    public static func same(_ lhs: String, _ rhs: String) -> Bool {
        lhs.utf8.elementsEqual(rhs.utf8)
    }
}
