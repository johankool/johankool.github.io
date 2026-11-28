/// A tick spacing of the form `mantissa × 10^exponent`, with mantissa 1, 2 or 5.
///
/// Keeping the step as integers lets tick labels be written exactly, without the rounding
/// noise of adding up `Double`s (0.1 + 0.2).
public struct Step: Equatable, Hashable, Sendable {
    public var mantissa: Int
    public var exponent: Int

    public init(mantissa: Int, exponent: Int) {
        self.mantissa = mantissa
        self.exponent = exponent
    }

    public var value: Double { Double(mantissa) * power10(exponent) }

    /// The smallest 1/2/5 step whose spacing on screen is at least `minPixels`.
    public static func smallest(atLeast minPixels: Double, pxPerUnit: Double) -> Step {
        let target = minPixels / pxPerUnit
        var exponent = 0
        while power10(exponent) > target { exponent -= 1 }
        while power10(exponent + 1) <= target { exponent += 1 }
        // Now 10^exponent <= target < 10^(exponent+1).
        for mantissa in [1, 2, 5] where Double(mantissa) * power10(exponent) >= target {
            return Step(mantissa: mantissa, exponent: exponent)
        }
        return Step(mantissa: 1, exponent: exponent + 1)
    }

    /// The power of ten at or below this step: 1, 2 and 5 all snap to 1 × 10^exponent.
    public var unit: Step { Step(mantissa: 1, exponent: exponent) }

    /// Finer divisions between labelled ticks, and how many of them make a half.
    public var subdivision: (step: Step, halfEvery: Int?) {
        switch mantissa {
        case 1: return (Step(mantissa: 1, exponent: exponent - 1), 5)
        case 2: return (Step(mantissa: 5, exponent: exponent - 1), 2)
        default: return (Step(mantissa: 1, exponent: exponent), nil)
        }
    }

    /// Rounds `x` to the nearest multiple of this step.
    public func snap(_ x: Double) -> Double {
        // For decimal steps, divide by a power of ten at the end: 54 / 10 is exactly 5.4,
        // where 54 × 0.1 is 5.4000000000000004.
        if exponent < 0 {
            let scale = power10(-exponent)
            let m = Double(mantissa)
            return (x * scale / m).rounded() * m / scale
        }
        let v = value
        return (x / v).rounded() * v
    }

    /// The exact decimal for `index × step`.
    public func label(index: Int64) -> String {
        NumberFormat.decimal(units: index * Int64(mantissa), exponent: exponent)
    }
}

@inline(__always)
func power10(_ exponent: Int) -> Double {
    var result = 1.0
    if exponent >= 0 {
        for _ in 0..<exponent { result *= 10 }
    } else {
        for _ in 0..<(-exponent) { result /= 10 }
    }
    return result
}
