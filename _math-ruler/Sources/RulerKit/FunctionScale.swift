/// Shared by the scales that put a function's values along a plain scale of its input, where
/// marks bunch up wherever the function changes slowly: the log-log and hyperbolic scales.
///
/// Candidate marks come in with a priority. The most important are placed first, and any that
/// would land too close to one already placed is left out; labels then get the same treatment.
enum MarkPicker {
    struct Candidate {
        var id: Int64
        var x: Double
        var label: String?
        var priority: Int
        var isIndex: Bool = false
    }

    static func ticks(_ candidates: [Candidate], minSpacing: Double) -> [Tick] {
        let order = candidates.indices.sorted {
            (candidates[$0].priority, candidates[$0].x.magnitude) < (candidates[$1].priority, candidates[$1].x.magnitude)
        }
        var placed: [Double] = []
        var kept: [Candidate] = []
        var ids = Set<Int64>()
        for i in order {
            let c = candidates[i]
            if ids.contains(c.id) { continue }
            var lo = 0, hi = placed.count
            while lo < hi {
                let mid = (lo + hi) / 2
                if placed[mid] < c.x { lo = mid + 1 } else { hi = mid }
            }
            let near = (lo < placed.count && placed[lo] - c.x < minSpacing) || (lo > 0 && c.x - placed[lo - 1] < minSpacing)
            if near { continue }
            placed.insert(c.x, at: lo)
            kept.append(c)
            ids.insert(c.id)
        }
        kept.sort { $0.x < $1.x }
        var ticks: [Tick] = []
        var priorities: [Int] = []
        for c in kept {
            ticks.append(Tick(
                index: c.id,
                x: c.x,
                kind: c.label != nil ? .major : (c.priority <= 3 ? .half : .minor),
                label: c.label,
                isIndex: c.isIndex
            ))
            priorities.append(c.priority)
        }
        return LogScale.removingOverlaps(ticks, priorities: priorities)
    }

    /// 1, 0.5, 0.2, 0.1 … down to 10^`finest`, and up from 10^`coarsest`: steps for values.
    static func steps(coarsest: Int, finest: Int) -> [Step] {
        var result: [Step] = []
        var e = coarsest
        while e >= finest {
            result.append(Step(mantissa: 1, exponent: e))
            if e > finest {
                result.append(Step(mantissa: 5, exponent: e - 1))
                result.append(Step(mantissa: 2, exponent: e - 1))
            }
            e -= 1
        }
        return result
    }

    static func multiple(_ v: Double, of step: Step) -> Bool {
        let ratio = v / step.value
        return (ratio - ratio.rounded()).magnitude < 1e-6
    }

    /// The position of the tick nearest to `u`, in scale units.
    static func snap(_ u: Double, ticks: [Tick], pxPerUnit px: Double) -> Double {
        guard var best = ticks.first else { return u }
        for tick in ticks where (tick.x / px - u).magnitude < (best.x / px - u).magnitude { best = tick }
        return best.x / px
    }

    /// The position of the next tick from `u` in `direction`.
    static func step(from u: Double, direction: Double, labelled: Bool, ticks: [Tick], pxPerUnit px: Double, fallback: Double) -> Double {
        let candidates = ticks
            .filter { !labelled || $0.kind == .major }
            .map { $0.x / px }
            .filter { direction > 0 ? $0 > u + 1e-9 : $0 < u - 1e-9 }
        guard !candidates.isEmpty else { return u + direction * fallback }
        return direction > 0 ? candidates.min()! : candidates.max()!
    }
}

/// A log-log scale, like a slide rule's LL scales: a number x sits at log₁₀(log₁₀ x), so 10 is at
/// 0, 10¹⁰ at 1 and 10^100 at 2, while numbers just above 1 spread out to the left. Against an
/// ordinary log scale it raises to powers: moving along by log B multiplies log A by B.
///
/// It holds numbers above 1, up to 10^300. Its partner, the LL0 scale, holds numbers below 1 at
/// log₁₀(−log₁₀ x), down to 10^−300: each one sits where its reciprocal sits on the LL scale, so
/// 0.5 is where 2 is and 0.1 where 10 is. Powers keep a number on its side of 1, so a ruler uses
/// one of the two at a time.
public enum LogLogScale {
    public static let lowest: Double = -6          // 1.0000023, or 0.9999977
    public static let highest: Double = 2.4771     // log₁₀(300): about 10^300, or 10^−300

    public static func position(_ x: Double) -> Double { log10(log10(x).magnitude) }
    public static func value(_ u: Double, belowOne: Bool = false) -> Double {
        belowOne ? exp10(-exp10(u)) : exp10(exp10(u))
    }

    static let minTickSpacing: Double = 7
    static let minLabelSpacing: Double = 44

    /// How many pixels one unit of x takes at x, at `px` pixels per decade of log x.
    static func pxPerValue(_ x: Double, px: Double) -> Double { px / (ln10 * x * ln(x)) }

    public static func ticks(from lower: Double, to upper: Double, pxPerDecade px: Double, belowOne: Bool = false) -> [Tick] {
        belowOne ? belowOneTicks(from: lower, to: upper, px: px) : aboveOneTicks(from: lower, to: upper, px: px)
    }

    /// The LL0 scale: numbers below 1, close to 1 on the left, tiny ones on the right.
    static func belowOneTicks(from lower: Double, to upper: Double, px: Double) -> [Tick] {
        let lower = max(lower, lowest - 0.5), upper = min(upper, highest)
        guard lower <= upper, px > 0 else { return [] }
        let vNear = value(lower, belowOne: true), vFar = value(upper, belowOne: true)
        var candidates: [MarkPicker.Candidate] = []

        func add(_ v: Double, priority: Int, labelled: Bool, id: Int64) {
            guard v > 0, v < 1 else { return }
            let u = position(v)
            guard u >= lower - 1e-9, u <= upper + 1e-9 else { return }
            var label: String?
            if labelled {
                // Down to a thousandth as decimals, smaller ones as powers of ten.
                if v >= 0.001 {
                    label = NumberFormat.format(v)
                } else if lead(v) == 1 {
                    label = "10" + LogScale.superscript(decade(log10(v) + 1e-9))
                }
            }
            candidates.append(MarkPicker.Candidate(id: id, x: u * px, label: label, priority: priority, isIndex: v == 0.1))
        }
        /// 1, 2 or 5 as the leading digit of x, else 0.
        func lead(_ x: Double) -> Double {
            guard x > 0 else { return 0 }
            return (x / power10(decade(log10(x))) * 1e6).rounded() / 1e6
        }

        // v·(−ln v) rises to 1/e at v = 1/e and falls again: marks of a step are far enough apart
        // where it stays below this step's limit, near 0 and near 1.
        func g(_ v: Double) -> Double { -v * ln(v) }
        let peakAt = 0.36787944117144233
        let steps = MarkPicker.steps(coarsest: -1, finest: -6)
        for (i, step) in steps.enumerated() {
            let limit = px * step.value / (minTickSpacing * ln10)
            var intervals: [(Double, Double)] = []
            if limit >= g(peakAt) {
                intervals = [(vFar, vNear)]
            } else {
                var lo = 0.0, hi = peakAt
                for _ in 0..<60 { let mid = (lo + hi) / 2; if g(mid) <= limit { lo = mid } else { hi = mid } }
                let v1 = lo
                lo = peakAt; hi = 1
                for _ in 0..<60 { let mid = (lo + hi) / 2; if g(mid) <= limit { hi = mid } else { lo = mid } }
                let v2 = hi
                intervals = [(vFar, min(vNear, v1)), (max(vFar, v2), vNear)]
            }
            for (low, high) in intervals where low <= high {
                let first = (low / step.value).rounded(.up), last = (high / step.value).rounded(.down)
                guard first <= last, last - first < 4000 else { continue }
                for n in Int64(first)...Int64(last) {
                    let v = step.snap(Double(n) * step.value)
                    guard v > 0, v < 1 else { continue }
                    if steps[0..<i].contains(where: { MarkPicker.multiple(v, of: $0) }) { continue }
                    let (l, nearOne) = (lead(v), lead(step.snap(1 - v)))
                    let priority: Int
                    if v == 0.1 { priority = 0 }
                    else if l == 1 || nearOne == 1 || v == 0.5 { priority = 1 }      // 0.01, 0.9, 0.99
                    else if l == 2 || l == 5 || nearOne == 2 || nearOne == 5 { priority = 2 }
                    else { priority = 3 + i }
                    let spacing = px * step.value / (ln10 * g(v))
                    add(v, priority: priority, labelled: priority <= 2 || spacing >= minLabelSpacing,
                        id: 3_000_000_000_000 + Int64((v * 10_000_000).rounded()))
                }
            }
        }
        // Below a millionth: 1 to 9 times a negative power of ten.
        if vFar < 0.000_001 {
            let eLow = max(7, -decade(log10(min(vNear, 0.000_001))))
            let eHigh = min(300, -decade(log10(vFar)) + 1)
            if eLow <= eHigh {
                for e in eLow...eHigh {
                    for m in 1...9 {
                        let lead = Double(e) / power10(decade(log10(Double(e))))
                        let nice = lead == 1 || lead == 2 || lead == 5
                        let priority = m == 1 ? (nice ? 1 : 2) : (m == 2 || m == 5 ? 4 : 5)
                        add(Double(m) * power10(-e), priority: priority, labelled: m == 1,
                            id: 4_000_000_000_000 + Int64(e) * 10 + Int64(m))
                    }
                }
            }
        }
        return MarkPicker.ticks(candidates, minSpacing: minTickSpacing)
    }

    /// The LL scale: numbers above 1.
    static func aboveOneTicks(from lower: Double, to upper: Double, px: Double) -> [Tick] {
        let lower = max(lower, lowest - 0.5), upper = min(upper, highest)
        guard lower <= upper, px > 0 else { return [] }
        let xLow = value(lower), xHigh = value(upper)
        var candidates: [MarkPicker.Candidate] = []

        func add(_ x: Double, priority: Int, labelled: Bool, id: Int64) {
            guard x > 1 else { return }
            let u = position(x)
            guard u >= lower - 1e-9, u <= upper + 1e-9 else { return }
            var label: String?
            if labelled {
                if x < 1_000_000 {
                    label = NumberFormat.format(x)
                } else {
                    let e = log10(x).rounded()
                    label = "10" + LogScale.superscript(Int(e))
                }
            }
            candidates.append(MarkPicker.Candidate(id: id, x: u * px, label: label, priority: priority, isIndex: x == 10))
        }

        // Up to a million: multiples of 1-2-5 steps, each only as far as its marks stay apart.
        let steps = MarkPicker.steps(coarsest: 5, finest: -6)
        let top = min(xHigh, 1_000_000)
        if xLow < top {
            for (i, step) in steps.enumerated() {
                // x·ln x grows with x; marks of this step are far enough apart below X.
                let limit = px * step.value / (minTickSpacing * ln10)
                var lo = 1.0, hi = 1_000_000.0
                if hi * ln(hi) <= limit { lo = hi } else {
                    for _ in 0..<60 {
                        let mid = (lo + hi) / 2
                        if mid * ln(mid) <= limit { lo = mid } else { hi = mid }
                    }
                }
                let reach = min(lo, top)
                guard reach > xLow else { continue }
                let first = (max(xLow, 1) / step.value).rounded(.up)
                let last = (reach / step.value).rounded(.down)
                guard first <= last, last - first < 4000 else { continue }
                for n in Int64(first)...Int64(last) {
                    let x = step.snap(Double(n) * step.value)
                    if steps[0..<i].contains(where: { MarkPicker.multiple(x, of: $0) }) { continue }
                    let whole = x == x.rounded()
                    let lead = x / power10(decade(log10(x)))
                    let priority: Int
                    if x == 10 { priority = 0 }
                    else if whole && (x == 2 || x == 3 || x == 5 || lead == 1) { priority = 1 }
                    else if whole && (lead == 2 || lead == 5) { priority = 2 }
                    else if whole { priority = 3 }
                    else { priority = 4 + i }
                    // Labelled where this step's marks are far enough apart for labels; the round
                    // numbers always try, and the overlap check decides.
                    let labelled = priority <= 2 || pxPerValue(x, px: px) * step.value >= minLabelSpacing
                    add(x, priority: priority, labelled: labelled, id: Int64((x * 1_000_000).rounded()))
                }
            }
        }
        // Beyond a million: 1 to 9 times a power of ten, labelled as powers.
        if xHigh > 1_000_000 {
            let eLow = max(6, Int(log10(max(xLow, 1_000_000)).rounded(.down)))
            let eHigh = min(300, Int(log10(xHigh).rounded(.up)))
            if eLow <= eHigh {
                for e in eLow...eHigh {
                    for m in 1...9 {
                        let x = Double(m) * power10(e)
                        // 10^10, 10^20, 10^50 and so on matter more than 10^13.
                        let lead = Double(e) / power10(decade(log10(Double(e))))
                        let nice = lead == 1 || lead == 2 || lead == 5
                        let priority = m == 1 ? (nice ? 1 : 2) : (m == 2 || m == 5 ? 4 : 5)
                        add(x, priority: priority, labelled: m == 1, id: 2_000_000_000_000 + Int64(e) * 10 + Int64(m))
                    }
                }
            }
        }
        return MarkPicker.ticks(candidates, minSpacing: minTickSpacing)
    }

    public static func snap(_ u: Double, pxPerDecade px: Double, belowOne: Bool = false) -> Double {
        let reach = 40 / px
        return MarkPicker.snap(u, ticks: ticks(from: u - reach, to: u + reach, pxPerDecade: px, belowOne: belowOne), pxPerUnit: px)
    }

    public static func step(from u: Double, direction: Double, labelled: Bool, pxPerDecade px: Double, belowOne: Bool = false) -> Double {
        let reach = max(0.5, 400 / px)
        let range = direction > 0 ? (u, u + reach) : (u - reach, u)
        return MarkPicker.step(from: u, direction: direction, labelled: labelled,
                               ticks: ticks(from: range.0, to: range.1, pxPerDecade: px, belowOne: belowOne), pxPerUnit: px, fallback: 0.05)
    }
}

/// Which hyperbolic function a scale shows.
public enum HyperbolicFunction: Equatable, Hashable, Sendable {
    case sine, cosine, tangent
}

/// The values of sinh, cosh or tanh, laid out under a plain scale of their input. sinh climbs
/// without end, tanh creeps towards ±1, and cosh comes down to 1 at 0 and goes back up.
public enum HyperbolicScale {
    static let minTickSpacing: Double = 7
    static let minLabelSpacing: Double = 40
    /// How far the input goes: sinh 20 is about 2.4 × 10⁸.
    public static let inputLimit: Double = 20

    public static func ticks(_ function: HyperbolicFunction, from lower: Double, to upper: Double, pxPerUnit px: Double) -> [Tick] {
        let lower = max(lower, -inputLimit), upper = min(upper, inputLimit)
        guard lower <= upper, px > 0 else { return [] }
        let steps = MarkPicker.steps(coarsest: 0, finest: -4)
        var candidates: [MarkPicker.Candidate] = []

        // Each branch: where it runs, which way, how to get from a value back to the input, and
        // how steep the function is at a value (input per value is 1 / slope).
        struct Branch {
            var low: Double, high: Double
            var id: Int64
            var inverse: (Double) -> Double
            var slope: (Double) -> Double
        }
        var branches: [Branch] = []
        switch function {
        case .sine:
            branches = [Branch(low: -inputLimit, high: inputLimit, id: 0, inverse: Hyperbolic.asinh, slope: { (1 + $0 * $0).squareRoot() })]
        case .tangent:
            branches = [Branch(low: -inputLimit, high: inputLimit, id: 0, inverse: Hyperbolic.atanh, slope: { 1 - $0 * $0 })]
        case .cosine:
            branches = [
                Branch(low: 0, high: inputLimit, id: 0, inverse: Hyperbolic.acosh, slope: { ($0 * $0 - 1).squareRoot() }),
                Branch(low: -inputLimit, high: 0, id: 1, inverse: { -Hyperbolic.acosh($0) }, slope: { ($0 * $0 - 1).squareRoot() }),
            ]
        }
        func apply(_ x: Double) -> Double {
            switch function {
            case .sine: return Hyperbolic.sinh(x)
            case .cosine: return Hyperbolic.cosh(x)
            case .tangent: return Hyperbolic.tanh(x)
            }
        }

        for branch in branches {
            let from = max(lower, branch.low), to = min(upper, branch.high)
            guard from <= to else { continue }
            let ends = (apply(from), apply(to))
            let vLow = min(ends.0, ends.1), vHigh = max(ends.0, ends.1)

            func add(_ v: Double, priority: Int, labelled: Bool) {
                // cosh 1 sits where the two branches meet: once is enough.
                if function == .cosine && branch.id == 1 && v == 1 { return }
                let x = branch.inverse(v)
                guard x.isFinite, x >= from - 1e-9, x <= to + 1e-9 else { return }
                let id = branch.id * 1_000_000_000_000 + Int64((v * 10_000).rounded()) + 500_000_000_000
                candidates.append(MarkPicker.Candidate(id: id, x: x * px, label: labelled ? NumberFormat.format(v) : nil,
                                                       priority: priority, isIndex: v == 0 || (function == .cosine && v == 1)))
            }

            for (i, step) in steps.enumerated() {
                // Marks of this step are far enough apart while the slope stays below this.
                let maxSlope = px * step.value / minTickSpacing
                let labelSlope = px * step.value / minLabelSpacing
                var low = vLow, high = vHigh
                switch function {
                case .sine:
                    let reach = maxSlope >= 1 ? (maxSlope * maxSlope - 1).squareRoot() : -1
                    low = max(low, -reach); high = min(high, reach)
                case .cosine:
                    high = min(high, (maxSlope * maxSlope + 1).squareRoot())
                case .tangent:
                    if maxSlope < 1 { high = min(high, 0); low = max(low, 0) } // only 0 where it's steepest
                }
                guard low <= high else { continue }
                let first = (low / step.value).rounded(.up), last = (high / step.value).rounded(.down)
                guard first <= last, last - first < 4000 else { continue }
                for n in Int64(first)...Int64(last) {
                    let v = step.snap(Double(n) * step.value)
                    if steps[0..<i].contains(where: { MarkPicker.multiple(v, of: $0) }) { continue }
                    if function == .tangent && v.magnitude >= 1 { continue }
                    let priority = v == 0 ? 0 : (v.magnitude == 1 ? 1 : (v == v.rounded() ? 2 : 3 + i))
                    // Whole numbers and halves always try for a label; the overlap check decides.
                    let round = v == v.rounded() || MarkPicker.multiple(v, of: Step(mantissa: 5, exponent: -1))
                    add(v, priority: priority, labelled: branch.slope(v) <= labelSlope || round)
                }
            }
            // Big values for sinh and cosh, and values creeping up to ±1 for tanh.
            switch function {
            case .sine, .cosine:
                for e in 1...8 {
                    for m in [1.0, 2, 5] {
                        let v = m * power10(e)
                        for signed in [v, -v] where signed >= vLow && signed <= vHigh {
                            add(signed, priority: m == 1 ? 1 : 2, labelled: true)
                        }
                    }
                }
            case .tangent:
                for e in 0...7 {
                    for m in [9.0, 9.5] {
                        let v = 1 - (10 - m) * power10(-e - 1)  // 0.9, 0.95, 0.99, 0.995 …
                        for signed in [v, -v] where signed >= vLow && signed <= vHigh {
                            add(signed, priority: 2 + e, labelled: true)
                        }
                    }
                }
            }
        }
        return MarkPicker.ticks(candidates, minSpacing: minTickSpacing)
    }
}
