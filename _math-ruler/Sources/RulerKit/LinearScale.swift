/// One tick on a scale. `index` counts minor steps from zero, so it is stable while the scale slides.
public struct Tick: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case minor, half, major }

    public var index: Int64
    /// Position from the scale's own zero, in pixels.
    public var x: Double
    public var kind: Kind
    public var label: String?
    public var isZero: Bool { index == 0 }
}

/// An endless linear scale: ticks for whichever values are on screen.
public enum LinearScale {
    /// Labels sit at least this far apart.
    public static let minLabelSpacing: Double = 56

    public static func majorStep(pxPerUnit: Double) -> Step {
        Step.smallest(atLeast: minLabelSpacing, pxPerUnit: pxPerUnit)
    }

    /// Ticks for values `from...to`, positioned relative to the scale's zero.
    public static func ticks(from lower: Double, to upper: Double, pxPerUnit: Double) -> [Tick] {
        let major = majorStep(pxPerUnit: pxPerUnit)
        let (minor, halfEvery) = major.subdivision
        let minorValue = minor.value
        let perMajor = Int64(major.mantissa) * Int64(power10(major.exponent - minor.exponent).rounded()) / Int64(minor.mantissa)

        let lowerIndex = (lower / minorValue).rounded(.down)
        let upperIndex = (upper / minorValue).rounded(.up)
        // Guard against a runaway range rather than trapping on the conversion.
        guard lowerIndex.isFinite, upperIndex.isFinite, lowerIndex <= upperIndex,
              lowerIndex.magnitude < 9e15, upperIndex.magnitude < 9e15, upperIndex - lowerIndex < 20_000
        else { return [] }
        let first = Int64(lowerIndex)
        let last = Int64(upperIndex)

        var ticks: [Tick] = []
        ticks.reserveCapacity(Int(last - first + 1))
        for index in first...last {
            let position = Double(index) * minorValue * pxPerUnit
            if index % perMajor == 0 {
                ticks.append(Tick(index: index, x: position, kind: .major, label: minor.label(index: index)))
            } else if let halfEvery, index % Int64(halfEvery) == 0 {
                ticks.append(Tick(index: index, x: position, kind: .half, label: nil))
            } else {
                ticks.append(Tick(index: index, x: position, kind: .minor, label: nil))
            }
        }
        return ticks
    }
}
