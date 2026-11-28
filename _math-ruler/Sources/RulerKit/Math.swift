// Logarithms without Foundation. On WebAssembly, ElementaryUI provides these C symbols
// (backed by JavaScript's Math); on the host they come from the C library.
@_extern(c, "log") func c_log(_ x: Double) -> Double
@_extern(c, "pow") func c_pow(_ x: Double, _ y: Double) -> Double

let ln10 = 2.302585092994046

/// log₁₀ of `x`.
@inline(__always) func log10(_ x: Double) -> Double { c_log(x) / ln10 }

/// 10 to the power `x`, exact for whole numbers.
func exp10(_ x: Double) -> Double {
    let whole = x.rounded()
    if (x - whole).magnitude < 1e-12, whole.magnitude < 300 { return power10(Int(whole)) }
    return c_pow(10, x)
}

/// The decade of a log₁₀ value, robust to rounding: log₁₀(1000) may come out as 2.9999999999999996.
@inline(__always) func decade(_ u: Double) -> Int { Int((u + 1e-9).rounded(.down)) }

// Sines and cosines: ElementaryUI provides these too. Their inverses aren't, so they're worked
// out below with Newton steps.
@_extern(c, "sin") func c_sin(_ x: Double) -> Double
@_extern(c, "cos") func c_cos(_ x: Double) -> Double

/// Trigonometry in degrees, cleaned up so the textbook values come out exact: sin 30° is 0.5,
/// not 0.49999999999999994, and sin 180° is 0, not 1.2 × 10⁻¹⁶.
public enum Trig {
    static let radiansPerDegree = Double.pi / 180

    /// Rounds away floating-point noise around values with up to nine decimals.
    static func clean(_ x: Double, tolerance: Double = 1e-12) -> Double {
        let rounded = (x * 1e9).rounded() / 1e9
        return (x - rounded).magnitude < tolerance ? rounded + 0 : x // + 0 turns −0 into 0
    }

    /// `a` brought into `0..<period`.
    static func reduce(_ a: Double, _ period: Double) -> Double {
        let r = a.truncatingRemainder(dividingBy: period)
        return r < 0 ? r + period : r
    }

    public static func sin(degrees a: Double) -> Double {
        guard a.isFinite else { return .nan }
        return clean(c_sin(reduce(a, 360) * radiansPerDegree))
    }

    public static func cos(degrees a: Double) -> Double {
        guard a.isFinite else { return .nan }
        return clean(c_cos(reduce(a, 360) * radiansPerDegree))
    }

    /// The tangent, or NaN at 90° and every 180° from there, where it has no value.
    public static func tan(degrees a: Double) -> Double {
        guard a.isFinite else { return .nan }
        let r = reduce(a, 180)
        if (r - 90).magnitude < 1e-9 { return .nan }
        let x = r * radiansPerDegree
        return clean(c_sin(x) / c_cos(x), tolerance: 1e-11)
    }

    /// atan in radians: a first guess good to a few thousandths, polished with Newton steps on
    /// sin t − v cos t = 0.
    static func atanRadians(_ v: Double) -> Double {
        guard !v.isNaN else { return .nan }
        if v.magnitude > 1 { return (v > 0 ? 1 : -1) * Double.pi / 2 - atanRadians(1 / v) }
        var t = v / (1 + 0.28 * v * v)
        for _ in 0..<4 {
            let s = c_sin(t), c = c_cos(t)
            t -= (s - v * c) / (c + v * s)
        }
        return t
    }

    /// The angle from −90° to 90° whose tangent is `v`.
    public static func atan(degrees v: Double) -> Double {
        clean(atanRadians(v) / radiansPerDegree, tolerance: 1e-9)
    }

    /// The angle from −90° to 90° whose sine is `v`, or NaN outside −1…1.
    public static func asin(degrees v: Double) -> Double {
        guard v.magnitude <= 1 else { return .nan }
        if v.magnitude == 1 { return v * 90 }
        return clean(atanRadians(v / (1 - v * v).squareRoot()) / radiansPerDegree, tolerance: 1e-9)
    }
}

@_extern(c, "exp") func c_exp(_ x: Double) -> Double

/// Natural logarithm.
@inline(__always) func ln(_ x: Double) -> Double { c_log(x) }

/// The hyperbolic functions and their inverses, from exp and log, cleaned up like `Trig` so
/// sinh 0 is exactly 0.
public enum Hyperbolic {
    public static func sinh(_ x: Double) -> Double {
        guard x.isFinite else { return x }
        // For small x, e^x − e^−x loses digits; the series is better.
        if x.magnitude < 1e-3 { return x + x * x * x / 6 }
        let e = c_exp(x)
        return Trig.clean((e - 1 / e) / 2)
    }

    public static func cosh(_ x: Double) -> Double {
        guard x.isFinite else { return .infinity }
        let e = c_exp(x)
        return Trig.clean((e + 1 / e) / 2)
    }

    public static func tanh(_ x: Double) -> Double {
        if x > 20 { return 1 }
        if x < -20 { return -1 }
        if x.magnitude < 1e-3 { return x - x * x * x / 3 }
        let e2 = c_exp(2 * x)
        return Trig.clean((e2 - 1) / (e2 + 1))
    }

    public static func asinh(_ v: Double) -> Double {
        guard v.isFinite else { return v }
        let m = v.magnitude
        let r = m < 1e-3 ? m - m * m * m / 6 : c_log(m + (m * m + 1).squareRoot())
        return Trig.clean(v < 0 ? -r : r)
    }

    /// The non-negative x with cosh x = v, or NaN below 1.
    public static func acosh(_ v: Double) -> Double {
        guard v >= 1 else { return .nan }
        return Trig.clean(c_log(v + (v * v - 1).squareRoot()))
    }

    /// The x with tanh x = v, or NaN outside −1…1.
    public static func atanh(_ v: Double) -> Double {
        guard v.magnitude < 1 else { return .nan }
        if v.magnitude < 1e-3 { return v + v * v * v / 3 }
        return Trig.clean(0.5 * c_log((1 + v) / (1 - v)))
    }
}
