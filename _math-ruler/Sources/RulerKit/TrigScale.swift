/// An endless scale of angles in degrees, labelled at steps that make sense for angles:
/// 15°, 30°, 45°, 90° and so on, and 1-2-5 below 5°.
public enum AngleScale {
    /// Labelled step, the step of the small ticks, and how many small ticks make a halfway mark.
    struct Steps {
        var label: Double
        var minor: Double
        var halfEvery: Int?
    }

    static let table: [Steps] = [
        Steps(label: 5, minor: 1, halfEvery: nil),
        Steps(label: 10, minor: 1, halfEvery: 5),
        Steps(label: 15, minor: 5, halfEvery: nil),
        Steps(label: 30, minor: 5, halfEvery: 3),
        Steps(label: 45, minor: 15, halfEvery: nil),
        Steps(label: 90, minor: 15, halfEvery: 3),
        Steps(label: 180, minor: 30, halfEvery: 3),
        Steps(label: 360, minor: 90, halfEvery: 2),
        Steps(label: 720, minor: 180, halfEvery: 2),
        Steps(label: 1800, minor: 360, halfEvery: nil),
        Steps(label: 3600, minor: 360, halfEvery: 5),
        Steps(label: 7200, minor: 720, halfEvery: 5),
        Steps(label: 18_000, minor: 3600, halfEvery: nil),
        Steps(label: 36_000, minor: 3600, halfEvery: 5),
    ]

    /// The steps for this zoom, or nil when labels fall below 5° and plain 1-2-5 steps take over.
    static func steps(pxPerDegree px: Double) -> Steps? {
        guard LinearScale.majorStep(pxPerUnit: px).value >= 5 else { return nil }
        let wanted = table.first { $0.label * px >= LinearScale.minLabelSpacing } ?? table[table.count - 1]
        // Drop the small ticks when they'd crowd together.
        return wanted.minor * px >= 6 ? wanted : Steps(label: wanted.label, minor: wanted.label, halfEvery: nil)
    }

    public static func ticks(from lower: Double, to upper: Double, pxPerDegree px: Double) -> [Tick] {
        guard let steps = steps(pxPerDegree: px) else {
            return LinearScale.ticks(from: lower, to: upper, pxPerUnit: px).map { tick in
                var tick = tick
                if let label = tick.label { tick.label = label + "\u{00B0}" }
                return tick
            }
        }
        let first = (lower / steps.minor).rounded(.down)
        let last = (upper / steps.minor).rounded(.up)
        guard first.isFinite, last.isFinite, first <= last, last - first < 20_000, first.magnitude < 1e15, last.magnitude < 1e15 else { return [] }
        let perLabel = Int64((steps.label / steps.minor).rounded())
        var ticks: [Tick] = []
        for i in Int64(first)...Int64(last) {
            let degrees = Double(i) * steps.minor
            let kind: Tick.Kind
            if i % perLabel == 0 {
                kind = .major
            } else if let halfEvery = steps.halfEvery, i % Int64(halfEvery) == 0 {
                kind = .half
            } else {
                kind = .minor
            }
            ticks.append(Tick(
                index: Int64(degrees),
                x: degrees * px,
                kind: kind,
                label: kind == .major ? NumberFormat.format(degrees) + "\u{00B0}" : nil,
                isIndex: i == 0
            ))
        }
        return ticks
    }

    /// The step dragged and stepped values land on: the smallest tick drawn.
    public static func snapStep(pxPerDegree px: Double) -> Double {
        steps(pxPerDegree: px)?.minor ?? LinearScale.majorStep(pxPerUnit: px).subdivision.step.value
    }

    /// The step for a big keyboard jump: from one label to the next.
    public static func labelStep(pxPerDegree px: Double) -> Double {
        steps(pxPerDegree: px)?.label ?? LinearScale.majorStep(pxPerUnit: px).value
    }

    public static func snap(_ degrees: Double, pxPerDegree px: Double) -> Double {
        if steps(pxPerDegree: px) == nil {
            return LinearScale.majorStep(pxPerUnit: px).subdivision.step.snap(degrees)
        }
        let step = snapStep(pxPerDegree: px)
        return (degrees / step).rounded() * step
    }
}

/// Which trigonometric function a scale shows.
public enum TrigFunction: Equatable, Hashable, Sendable {
    case sine, cosine, tangent
}

/// A scale for sin, cos or tan, laid out along an angle scale: each value sits under every
/// angle that gives it. The sine and cosine scales swing from −1 to 1 and back again, every 360°;
/// the tangent scale runs off to ever bigger numbers towards 90°, and starts again every 180°.
///
/// The tangent scale marks its asymptotes with ±∞.
///
/// Ticks bunch up where the function changes slowly (around the top of a sine wave), so they're
/// picked most important first, and any that would land too close to one already chosen is left out.
public enum TrigScale {
    public static let minTickSpacing: Double = 7
    public static let minLabelSpacing: Double = 40

    static let valueSteps: [Step] = [
        Step(mantissa: 1, exponent: 0), Step(mantissa: 5, exponent: -1), Step(mantissa: 2, exponent: -1),
        Step(mantissa: 1, exponent: -1), Step(mantissa: 5, exponent: -2), Step(mantissa: 2, exponent: -2),
        Step(mantissa: 1, exponent: -2), Step(mantissa: 5, exponent: -3), Step(mantissa: 2, exponent: -3),
        Step(mantissa: 1, exponent: -3),
    ]

    /// Where the function climbs fastest, one unit of value takes this many pixels.
    static func pxPerValue(pxPerDegree px: Double) -> Double { px / Trig.radiansPerDegree }

    /// The finest value step that is still `minPixels` apart where the ticks spread out most.
    static func step(pxPerDegree px: Double, minPixels: Double) -> Int {
        var best = 0
        for (i, step) in valueSteps.enumerated() where pxPerValue(pxPerDegree: px) * step.value >= minPixels {
            best = i
        }
        return best
    }

    struct Candidate {
        var value: Double
        var degrees: Double
        var branch: Int64
        var priority: Int
        var labelled: Bool
        var half: Bool
        /// Where the tangent jumps from +∞ to −∞, at 90° and every 180° from there.
        var isAsymptote = false
    }

    public static func ticks(_ function: TrigFunction, from lower: Double, to upper: Double, pxPerDegree px: Double) -> [Tick] {
        // cos A is sin(A + 90°): the sine scale, 90° to the left.
        if function == .cosine {
            return ticks(.sine, from: lower + 90, to: upper + 90, pxPerDegree: px).map { tick in
                var tick = tick
                tick.x -= 90 * px
                return tick
            }
        }
        guard lower.isFinite, upper.isFinite, lower <= upper, px > 0 else { return [] }
        // Zoomed out this far, the waves blur together.
        guard (upper - lower) / 180 < 400 else { return [] }

        let fine = step(pxPerDegree: px, minPixels: minTickSpacing)
        let labelIndex = step(pxPerDegree: px, minPixels: minLabelSpacing)
        let labelStep = valueSteps[labelIndex]
        let halfStep = valueSteps[min(labelIndex + 1, fine)]

        var candidates: [Candidate] = []
        let firstBranch = Int64(((lower + 90) / 180).rounded(.down))
        let lastBranch = Int64(((upper + 90) / 180).rounded(.down))
        for branch in firstBranch...lastBranch {
            // Branch j runs from −90° + 180°·j to 90° + 180°·j, where the function only climbs or
            // only falls: the sine climbs on even branches and falls on odd ones.
            let start = -90 + 180 * Double(branch)
            let end = start + 180
            let from = max(lower, start), to = min(upper, end)
            guard from <= to else { continue }
            let rising = function == .tangent || branch % 2 == 0
            func position(_ v: Double) -> Double {
                switch function {
                case .tangent: return Trig.atan(degrees: v) + 180 * Double(branch)
                default:
                    let base = Trig.asin(degrees: v)
                    return rising ? base + 180 * Double(branch) : 180 * Double(branch) - base
                }
            }
            let vLow: Double, vHigh: Double
            if function == .tangent {
                // Towards the ends of a branch the tangent runs off to −∞ and +∞.
                vLow = from <= start + 1e-9 ? -bigTangent : max(Trig.tan(degrees: from), -bigTangent)
                vHigh = to >= end - 1e-9 ? bigTangent : min(Trig.tan(degrees: to), bigTangent)
            } else {
                let ends = (Trig.sin(degrees: from), Trig.sin(degrees: to))
                vLow = min(ends.0, ends.1)
                vHigh = max(ends.0, ends.1)
            }

            func add(_ v: Double, stepIndex: Int) {
                // Where two branches meet (sin = ±1), the mark belongs to the rising one.
                if function == .sine && !rising && v.magnitude == 1 { return }
                let a = position(v)
                guard a >= lower - 1e-9, a <= upper + 1e-9, a > start - 1e-9, a < end + 1e-9 else { return }
                let whole = v == v.rounded()
                candidates.append(Candidate(
                    value: v,
                    degrees: a,
                    branch: branch,
                    priority: priority(v, stepIndex: stepIndex),
                    labelled: multiple(v, of: labelStep) || (whole && v.magnitude >= 1),
                    half: multiple(v, of: halfStep)
                ))
            }

            // Multiples of each step, coarse to fine. On a tangent scale the ticks for a fine step
            // stop where they'd bunch up, well before the numbers run away.
            for (i, step) in valueSteps.enumerated() where i <= fine {
                var reach = Double.infinity
                if function == .tangent {
                    let spread = pxPerValue(pxPerDegree: px) * step.value / minTickSpacing
                    reach = max(1, (max(0, spread - 1)).squareRoot())
                }
                let low = max(vLow, -reach), high = min(vHigh, reach)
                guard low <= high else { continue }
                let first = (low / step.value).rounded(.up), last = (high / step.value).rounded(.down)
                guard first <= last, last - first < 5000 else { continue }
                for n in Int64(first)...Int64(last) {
                    let v = step.snap(Double(n) * step.value)
                    // Each value once, at the coarsest step it belongs to.
                    if valueSteps[0..<i].contains(where: { multiple(v, of: $0) }) { continue }
                    add(v, stepIndex: i)
                }
            }
            // Big tangents: 1, 2 and 5 times a power of ten, and the asymptote at the branch's end.
            if function == .tangent {
                if end >= lower && end <= upper {
                    candidates.append(Candidate(value: 0, degrees: end, branch: branch, priority: 0, labelled: true, half: false, isAsymptote: true))
                }
                for e in 1...6 {
                    for m in [1.0, 2, 5] {
                        let v = m * power10(e)
                        for signed in [v, -v] where signed >= vLow && signed <= vHigh {
                            add(signed, stepIndex: 0)
                        }
                    }
                }
            }
        }

        // Most important first; a tick too close to one already placed is left out.
        let order = candidates.indices.sorted {
            (candidates[$0].priority, candidates[$0].degrees.magnitude) < (candidates[$1].priority, candidates[$1].degrees.magnitude)
        }
        var placed: [Double] = [] // sorted pixel positions
        var kept: [Candidate] = []
        for i in order {
            let x = candidates[i].degrees * px
            var lo = 0, hi = placed.count
            while lo < hi {
                let mid = (lo + hi) / 2
                if placed[mid] < x { lo = mid + 1 } else { hi = mid }
            }
            let near = (lo < placed.count && placed[lo] - x < minTickSpacing) || (lo > 0 && x - placed[lo - 1] < minTickSpacing)
            if near { continue }
            placed.insert(x, at: lo)
            kept.append(candidates[i])
        }
        kept.sort { $0.degrees < $1.degrees }

        var ticks: [Tick] = []
        var priorities: [Int] = []
        for c in kept {
            ticks.append(Tick(
                // Each branch gets a block of ids; values (up to ±10⁷, in thousandths) sit in its middle.
                index: c.branch * 100_000_000_000 + (c.isAsymptote ? 90_000_000_000 : Int64((c.value * 1000).rounded()) + 20_000_000_000),
                x: c.degrees * px,
                kind: c.labelled ? .major : (c.half ? .half : .minor),
                label: c.isAsymptote ? "\u{00B1}\u{221E}" : (c.labelled ? NumberFormat.format(c.value) : nil),
                isIndex: c.value == 0 && !c.isAsymptote
            ))
            priorities.append(c.priority)
        }
        return LogScale.removingOverlaps(ticks, priorities: priorities)
    }

    /// The angle of the tick nearest to `degrees` on this function's scale, so the glass lands
    /// on values you can read.
    public static func snap(_ function: TrigFunction, _ degrees: Double, pxPerDegree px: Double) -> Double {
        let reach = 40 / px
        let nearby = ticks(function, from: degrees - reach, to: degrees + reach, pxPerDegree: px)
        guard var best = nearby.first else { return degrees }
        for tick in nearby where (tick.x / px - degrees).magnitude < (best.x / px - degrees).magnitude {
            best = tick
        }
        return best.x / px
    }

    /// The angle of the next tick from `degrees` in `direction` (+1 or −1); labelled ones only if `labelled`.
    public static func step(_ function: TrigFunction, from degrees: Double, direction: Double, labelled: Bool, pxPerDegree px: Double) -> Double {
        let reach = max(5, 400 / px)
        let range = direction > 0 ? (degrees + 1e-9, degrees + reach) : (degrees - reach, degrees - 1e-9)
        let candidates = ticks(function, from: range.0, to: range.1, pxPerDegree: px)
            .filter { !labelled || $0.kind == .major }
            .map { $0.x / px }
            .filter { direction > 0 ? $0 > degrees + 1e-9 : $0 < degrees - 1e-9 }
        guard !candidates.isEmpty else { return degrees + direction * (labelled ? 15 : 1) }
        return direction > 0 ? candidates.min()! : candidates.max()!
    }

    /// The largest tangent marked.
    static let bigTangent: Double = 10_000_000

    /// Which ticks matter most when they crowd: 0, then ±1, then powers of ten, other whole
    /// numbers, and fractions, coarse ones first.
    static func priority(_ v: Double, stepIndex: Int) -> Int {
        if v == 0 { return 0 }
        let m = v.magnitude
        if m == 1 { return 1 }
        if m == m.rounded() {
            var p = m
            while p >= 10, p.truncatingRemainder(dividingBy: 10) == 0 { p /= 10 }
            return p == 1 ? 2 : 3
        }
        return 4 + stepIndex
    }

    static func multiple(_ v: Double, of step: Step) -> Bool {
        let ratio = v / step.value
        return (ratio - ratio.rounded()).magnitude < 1e-6
    }
}
