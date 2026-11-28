/// The addition slide rule: two endless scales and a hairline.
///
/// The bottom scale is shifted so its 0 sits under **A** on the top scale. The hairline reads
/// **B** on the bottom scale and, directly above it, **C = A + B** on the top scale.
public struct AdditionRuler: Equatable, Sendable {
    public enum Handle: Equatable, Hashable, Sendable {
        /// Slides the top scale: A changes, B stays, so C follows.
        case top
        /// Slides the bottom scale under a fixed hairline: A and B trade, C stays.
        case bottom
        /// Moves the hairline: B and C change together, A stays.
        case hairline
        /// Moves everything at once: nothing changes but the view.
        case all
    }

    public static let valueLimit: Double = 1_000_000_000
    public static let zoomRange: ClosedRange<Double> = 0.000_1...1_000_000

    public var a: Double
    public var b: Double
    /// The top-scale value at the left edge of the view.
    public var origin: Double
    public var pxPerUnit: Double

    public init(a: Double = 3, b: Double = 4, origin: Double = -1.5, pxPerUnit: Double = 64) {
        self.a = a
        self.b = b
        self.origin = origin
        self.pxPerUnit = pxPerUnit
    }

    public var c: Double { a + b }

    // MARK: Geometry

    /// Screen position of a value on the top scale.
    public func topX(_ value: Double) -> Double { (value - origin) * pxPerUnit }
    /// Screen position of a value on the bottom scale.
    public func bottomX(_ value: Double) -> Double { topX(value + a) }
    /// Where the top scale's zero is; its ticks are laid out from here.
    public var topZeroX: Double { topX(0) }
    /// Where the bottom scale's zero is, right under A.
    public var bottomZeroX: Double { topX(a) }
    public var hairlineX: Double { topX(c) }

    /// The visible value range of the top scale for a view `width` wide.
    public func topRange(width: Double, margin: Double = 48) -> (Double, Double) {
        (origin - margin / pxPerUnit, origin + (width + margin) / pxPerUnit)
    }

    public func bottomRange(width: Double, margin: Double = 48) -> (Double, Double) {
        let (lower, upper) = topRange(width: width, margin: margin)
        return (lower - a, upper - a)
    }

    // MARK: Snapping

    public var labelStep: Step { LinearScale.majorStep(pxPerUnit: pxPerUnit) }
    /// Dragged values land on the smallest tick that's drawn, so whatever you can see you can hit.
    public var snapStep: Step { labelStep.subdivision.step }
    /// How many decimals are worth showing at this zoom.
    public var fractionDigits: Int { max(0, -snapStep.exponent) }

    // MARK: Dragging

    /// The ruler after dragging `handle` by `dx` pixels, starting from `start`.
    ///
    /// Working from the state at the start of the drag keeps snapping steady: the values jump
    /// from one tick to the next, and the scale under the pointer follows them exactly.
    public static func dragging(_ handle: Handle, from start: AdditionRuler, by dx: Double) -> AdditionRuler {
        var ruler = start
        let du = dx / start.pxPerUnit
        let snap = start.snapStep
        switch handle {
        case .top:
            // The top scale moves right, so the value above the bottom zero gets smaller.
            ruler.a = Self.clamp(snap.snap(start.a - du))
            ruler.origin = start.origin - (start.a - ruler.a)
        case .bottom:
            ruler.a = Self.clamp(snap.snap(start.a + du))
            ruler.b = Self.clamp(start.b - (ruler.a - start.a))
        case .hairline:
            ruler.b = Self.clamp(snap.snap(start.b + du))
        case .all:
            ruler.origin = start.origin - du
        }
        return ruler
    }

    /// One keyboard step for `handle`: `direction` is +1 or -1, `large` jumps a labelled step.
    public mutating func nudge(_ handle: Handle, direction: Double, large: Bool) {
        let step = (large ? labelStep.value : snapStep.value) * direction
        switch handle {
        case .top:
            // Like dragging the top scale to the left by one step: A grows.
            let newA = Self.clamp(snapStep.snap(a + step))
            origin += newA - a
            a = newA
        case .bottom:
            let newA = Self.clamp(snapStep.snap(a + step))
            b = Self.clamp(b - (newA - a))
            a = newA
        case .hairline:
            b = Self.clamp(snapStep.snap(b + step))
        case .all:
            origin -= step
        }
    }

    // MARK: Editing

    public mutating func setA(_ value: Double) { a = Self.clamp(value) }
    public mutating func setB(_ value: Double) { b = Self.clamp(value) }
    public mutating func setC(_ value: Double) { b = Self.clamp(Self.clamp(value) - a) }

    // MARK: Viewport

    /// Zooms by `factor`, keeping the value under `anchorX` in place.
    public mutating func zoom(by factor: Double, at anchorX: Double) {
        let anchored = origin + anchorX / pxPerUnit
        pxPerUnit = min(max(pxPerUnit * factor, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        origin = anchored - anchorX / pxPerUnit
    }

    /// Scrolls, and zooms out if needed, so both zeros and the hairline are on screen.
    public mutating func reveal(width: Double, margin: Double = 72, force: Bool = false) {
        guard width > margin * 2 else { return }
        let values = [0, a, c]
        var lower = values.min()!
        var upper = values.max()!
        let usable = width - margin * 2
        if (upper - lower) * pxPerUnit > usable {
            pxPerUnit = max(usable / (upper - lower), Self.zoomRange.lowerBound)
        }
        let leftValue = origin + margin / pxPerUnit
        let rightValue = origin + (width - margin) / pxPerUnit
        if !force && lower >= leftValue && upper <= rightValue { return }
        // Centre what has to be seen.
        lower = lower * pxPerUnit
        upper = upper * pxPerUnit
        origin = ((lower + upper) / 2 - width / 2) / pxPerUnit
    }

    static func clamp(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, -valueLimit), valueLimit)
    }
}
