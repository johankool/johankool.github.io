/// An endless logarithmic scale: equal distances are equal factors, and every factor of ten
/// (a decade) looks the same.
///
/// Positions are in decades: a value `v` sits at `log₁₀(v)` decades from the 1.
/// How many ticks are drawn depends on the zoom: whole decades when zoomed far out, then
/// 1-2-5, then every whole number, then tenths and finer near the start of each decade, where
/// a log scale has the most room.
public enum LogScale {
    /// Ticks at least this far apart.
    public static let minTickSpacing: Double = 7
    /// Fractional labels (1.5, 1.25) at least this far apart before overlap is checked.
    public static let minLabelSpacing: Double = 30
    /// Whole-number labels are short, so they may sit closer.
    public static let minWholeLabelSpacing: Double = 16

    /// Finer and finer steps within a decade's whole-number intervals, as 1/2/5 × 10^e.
    static let steps: [Step] = [
        Step(mantissa: 1, exponent: 0), Step(mantissa: 5, exponent: -1), Step(mantissa: 2, exponent: -1),
        Step(mantissa: 1, exponent: -1), Step(mantissa: 5, exponent: -2), Step(mantissa: 2, exponent: -2),
        Step(mantissa: 1, exponent: -2), Step(mantissa: 5, exponent: -3), Step(mantissa: 2, exponent: -3),
        Step(mantissa: 1, exponent: -3),
    ]

    /// The finest step for the interval `k…k+1` whose narrowest gap (at the top end) is at least
    /// `minPixels` wide, or nil if not even whole numbers fit there.
    static func step(forInterval k: Int, pxPerDecade px: Double, minPixels: Double) -> Step? {
        var best: Step?
        for step in steps {
            let top = Double(k + 1)
            let gap = px * log10(top / (top - step.value))
            if gap >= minPixels { best = step } else { break }
        }
        return best
    }

    /// Whether `fine` fits a whole number of times into `coarse`.
    static func divides(_ fine: Step, _ coarse: Step) -> Bool {
        let ratio = coarse.value / fine.value
        return (ratio - ratio.rounded()).magnitude < 1e-9
    }

    /// When whole numbers don't fit: which mantissas still get a tick (or a label).
    static func coarseMantissas(pxPerDecade px: Double, minPixels: Double) -> [Int]? {
        // 1, 2, 5: the narrowest gap is 5 → 10, a factor of two.
        if px * log10(2) >= minPixels { return [1, 2, 5] }
        if px * log10(10) >= minPixels { return [1] }
        return nil
    }

    /// Every how many decades to mark when even single decades are too close together.
    static func decadeStride(pxPerDecade px: Double, minPixels: Double) -> Int {
        var stride = 1
        for candidate in [1, 2, 5, 10, 20, 50, 100] {
            stride = candidate
            if Double(candidate) * px >= minPixels { break }
        }
        return stride
    }

    /// Ticks for positions `lower...upper` (in decades), positioned relative to the 1.
    public static func ticks(from lower: Double, to upper: Double, pxPerDecade px: Double) -> [Tick] {
        guard lower.isFinite, upper.isFinite, lower <= upper, px > 0 else { return [] }
        let lower = max(lower, -15), upper = min(upper, 15)
        guard lower <= upper else { return [] }
        var ticks: [Tick] = []
        /// How much each label matters when labels collide: lower wins.
        var priorities: [Int] = []

        func add(decade d: Int, units: Int64, exponent: Int, major: Bool, half: Bool) {
            // The tick's value is units × 10^(exponent + d); its mantissa is units × 10^exponent.
            let mantissa = Double(units) * power10(exponent)
            let u = Double(d) + log10(mantissa)
            guard u >= lower - 1e-9, u <= upper + 1e-9 else { return }
            let scaled = units * Int64(power10(5 + exponent).rounded())
            let isIndex = d == 0 && scaled == 100_000
            let priority: Int
            switch scaled {
            case 100_000: priority = 0                 // 1, 10, 100…
            case 200_000, 500_000: priority = 1        // 2 and 5
            case _ where scaled % 100_000 == 0: priority = 2   // other whole numbers
            case _ where scaled % 50_000 == 0: priority = 3    // halves
            default: priority = 4
            }
            priorities.append(priority)
            ticks.append(Tick(
                index: Int64(d) * 10_000_000 + scaled,
                x: u * px,
                kind: major ? .major : (half ? .half : .minor),
                label: major ? label(units: units, exponent: exponent, decade: d) : nil,
                isIndex: isIndex
            ))
        }

        let firstDecade = decade(lower)
        let lastDecade = decade(upper)

        // Zoomed far out: only some decades.
        if coarseMantissas(pxPerDecade: px, minPixels: minTickSpacing) == nil {
            let tickStride = decadeStride(pxPerDecade: px, minPixels: minTickSpacing)
            let labelStride = decadeStride(pxPerDecade: px, minPixels: minLabelSpacing + 12)
            for d in firstDecade...lastDecade where d % tickStride == 0 {
                add(decade: d, units: 1, exponent: 0, major: d % labelStride == 0, half: false)
            }
            return removingOverlaps(ticks, priorities: priorities)
        }

        let labelMantissas = coarseMantissas(pxPerDecade: px, minPixels: minWholeLabelSpacing)
        let labelStride = labelMantissas == nil ? decadeStride(pxPerDecade: px, minPixels: minLabelSpacing + 12) : 1

        for d in firstDecade...lastDecade {
            let allWholeFit = step(forInterval: 9, pxPerDecade: px, minPixels: minTickSpacing) != nil
            if !allWholeFit {
                // 1, 2 and 5 only.
                let marks = coarseMantissas(pxPerDecade: px, minPixels: minTickSpacing) ?? [1]
                for m in marks {
                    let labelled = (labelMantissas?.contains(m) ?? false) || (m == 1 && d % labelStride == 0)
                    add(decade: d, units: Int64(m), exponent: 0, major: labelled, half: false)
                }
                continue
            }
            for k in 1...9 {
                guard var tickStep = step(forInterval: k, pxPerDecade: px, minPixels: minTickSpacing) else { continue }
                // Fractional labels only; whole numbers are decided below.
                let labelStep = step(forInterval: k, pxPerDecade: px, minPixels: minLabelSpacing).flatMap { $0.value < 1 ? $0 : nil }
                // Labels must land on ticks: 0.2 ticks can't carry 0.5 labels, so coarsen the ticks.
                if let labelStep {
                    while !divides(tickStep, labelStep), let coarser = steps.last(where: { $0.value > tickStep.value + 1e-12 }) {
                        tickStep = coarser
                    }
                }
                // Whole numbers that can't all carry a label fall back to 1, 2, 5 (and the decade).
                let wholeLabelled: Bool = {
                    if step(forInterval: k, pxPerDecade: px, minPixels: minWholeLabelSpacing) != nil { return true }
                    if let labelMantissas { return labelMantissas.contains(k) }
                    return k == 1 && d % labelStride == 0
                }()
                let e = tickStep.exponent
                let unitsPerWhole = Int64(power10(-e).rounded())
                let stepUnits = Int64(tickStep.mantissa)
                let count = unitsPerWhole / stepUnits
                for j in 0..<count {
                    let units = Int64(k) * unitsPerWhole + j * stepUnits
                    let isWhole = j == 0
                    var labelled = isWhole && wholeLabelled
                    if !isWhole, let labelStep {
                        // Labelled when it falls on the label step.
                        let labelUnits = Int64(labelStep.mantissa) * Int64(power10(labelStep.exponent - e).rounded())
                        labelled = labelUnits > 0 && (j * stepUnits) % labelUnits == 0
                    }
                    // Halfway marks stand out a little, like on a linear scale.
                    let isHalf = !isWhole && (j * stepUnits * 2) == unitsPerWhole
                    add(decade: d, units: units, exponent: e, major: labelled, half: isWhole || isHalf)
                }
            }
        }
        return removingOverlaps(ticks, priorities: priorities)
    }

    /// Roughly how wide a label is drawn, in pixels (15px semibold, tabular digits).
    static func labelWidth(_ label: String) -> Double {
        Double(label.unicodeScalars.count) * 8.8 + 8
    }

    /// Drops labels that would overlap, keeping the ones that matter most: decades, then 2 and 5,
    /// then other whole numbers, then fractions. A tick that loses its label keeps its mark.
    static func removingOverlaps(_ ticks: [Tick], priorities: [Int]) -> [Tick] {
        var result = ticks
        let labelled = result.indices.filter { result[$0].label != nil }
        let order = labelled.sorted { (priorities[$0], result[$0].x) < (priorities[$1], result[$1].x) }
        var taken: [(Double, Double)] = []
        for i in order {
            let half = labelWidth(result[i].label!) / 2
            let span = (result[i].x - half, result[i].x + half)
            if taken.contains(where: { span.0 < $0.1 && $0.0 < span.1 }) {
                result[i].label = nil
                result[i].kind = .half
            } else {
                taken.append(span)
            }
        }
        return result
    }

    /// The label for `units × 10^exponent` in decade `d`. Far-out decades are written as powers
    /// of ten, which only the decade marks get.
    static func label(units: Int64, exponent: Int, decade d: Int) -> String? {
        let isDecadeMark = units == Int64(power10(-exponent).rounded())
        if d >= 6 || d <= -4 {
            return isDecadeMark ? "10" + superscript(d) : nil
        }
        return NumberFormat.decimal(units: units, exponent: exponent + d)
    }

    static func superscript(_ n: Int) -> String {
        let digits: [UInt32] = [0x2070, 0x00B9, 0x00B2, 0x00B3, 0x2074, 0x2075, 0x2076, 0x2077, 0x2078, 0x2079]
        var scalars: [Unicode.Scalar] = []
        if n < 0 { scalars.append(Unicode.Scalar(0x207B)!) }
        var rest = n.magnitude
        var reversed: [Unicode.Scalar] = []
        repeat {
            reversed.append(Unicode.Scalar(digits[Int(rest % 10)])!)
            rest /= 10
        } while rest > 0
        scalars += reversed.reversed()
        var text = ""
        text.unicodeScalars.append(contentsOf: scalars)
        return text
    }

    /// The position (in decades) of the tick nearest to `u` at this zoom.
    public static func snap(_ u: Double, pxPerDecade px: Double) -> Double {
        let reach = 60 / px
        let nearby = ticks(from: u - reach, to: u + reach, pxPerDecade: px)
        guard var best = nearby.first else { return u }
        for tick in nearby where (tick.x / px - u).magnitude < (best.x / px - u).magnitude {
            best = tick
        }
        return best.x / px
    }

    /// The position of the next tick from `u` in `direction` (+1 or -1); labelled ticks only if `labelled`.
    public static func step(from u: Double, direction: Double, labelled: Bool, pxPerDecade px: Double) -> Double {
        let reach = max(1.5, 400 / px)
        let range = direction > 0 ? (u + 1e-9, u + reach) : (u - reach, u - 1e-9)
        let candidates = ticks(from: range.0, to: range.1, pxPerDecade: px)
            .filter { !labelled || $0.kind == .major }
            .map { $0.x / px }
            .filter { direction > 0 ? $0 > u + 1e-9 : $0 < u - 1e-9 }
        guard !candidates.isEmpty else { return u + direction * (labelled ? 1 : 0.1) }
        return direction > 0 ? candidates.min()! : candidates.max()!
    }
}
