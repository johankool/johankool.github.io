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
