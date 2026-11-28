/// The values of the equation, in the order they're written.
public enum Field: Equatable, Hashable, Sendable, CaseIterable {
    case a, b, c
}

/// How values are laid out along a scale.
public enum ScaleKind: Equatable, Hashable, Sendable {
    /// Equal distances are equal differences: for adding and subtracting.
    case linear
    /// Equal distances are equal factors: for multiplying. Only positive numbers fit.
    case logarithmic
}

/// What the slide rule computes. Every operation uses the same two scales and the same moves;
/// the kind of scale and which reading is called A, B or C differ.
public enum Operation: Equatable, Hashable, Sendable, CaseIterable {
    /// A + B = C: A sits above the bottom scale's 0, B and C under the glass.
    case addition
    /// A − B = C: B sits under A in the glass, and the bottom scale's 0 points at C.
    case subtraction
    /// A × B = C on log scales: A sits above the bottom scale's 1, B and C under the glass.
    case multiplication
    /// A ÷ B = C on log scales: B sits under A in the glass, and the bottom scale's 1 points at C.
    case division
    /// A² = C: A on the bottom log scale, C straight above it on a top scale with two decades in
    /// the length of one, so its readings are doubled.
    case square
    /// √A = C: the same scales read the other way, A on the top scale and C below it.
    case squareRoot
    /// A³ = C: like A², with three decades in the length of one on the top scale.
    case cube
    /// ∛A = C: the cubes scale read the other way.
    case cubeRoot

    public var symbol: String {
        switch self {
        case .addition: return "+"
        case .subtraction: return "\u{2212}"
        case .multiplication: return "\u{00D7}"
        case .division: return "\u{00F7}"
        case .square: return "\u{00B2}"
        case .squareRoot: return "\u{221A}"
        case .cube: return "\u{00B3}"
        case .cubeRoot: return "\u{221B}"
        }
    }

    /// Whether the operation takes A and B (binary) or only A (unary).
    public var isUnary: Bool { power > 1 }

    /// For the one-input rulers: the power on the top scale (2 for squares, 3 for cubes), else 1.
    public var power: Int {
        switch self {
        case .square, .squareRoot: return 2
        case .cube, .cubeRoot: return 3
        default: return 1
        }
    }

    /// For the one-input rulers: whether C is a root of A (√A, ∛A) rather than a power (A², A³).
    public var isRoot: Bool { self == .squareRoot || self == .cubeRoot }

    /// The values the equation shows.
    public var fields: [Field] { isUnary ? [.a, .c] : [.a, .b, .c] }

    /// The equation written out with these numbers (or letters), like "3 + 4 = 7" or "√9 = 3".
    public func written(a: String, b: String, c: String) -> String {
        switch self {
        case .square, .cube: return a + symbol + " = " + c
        case .squareRoot, .cubeRoot: return symbol + a + " = " + c
        default: return a + " " + symbol + " " + b + " = " + c
        }
    }

    /// The formula as a name, like "A + B = C".
    public var title: String { written(a: "A", b: "B", c: "C") }

    public var scale: ScaleKind {
        switch self {
        case .addition, .subtraction: return .linear
        case .multiplication, .division, .square, .squareRoot, .cube, .cubeRoot: return .logarithmic
        }
    }

    /// How many top-scale units fit in one bottom-scale unit: 2 for the squares scale, which
    /// packs two decades into the length of one, 3 for the cubes scale.
    public var topScaleFactor: Double { Double(power) }

    /// Whether C is read under the glass (adding, multiplying) or at the bottom scale's index
    /// (subtracting, dividing: the same moves, read backwards).
    var readsResultUnderGlass: Bool { self == .addition || self == .multiplication }

    /// For one-input rulers: whether A is read on the top scale (√A) or the bottom one (A²).
    var readsInputOnTop: Bool { isRoot }

    /// C from A and B.
    public func apply(_ a: Double, _ b: Double) -> Double {
        switch self {
        case .addition: return a + b
        case .subtraction: return a - b
        case .multiplication: return a * b
        case .division: return a / b
        case .square: return a * a
        case .squareRoot: return a >= 0 ? a.squareRoot() : .nan
        case .cube: return a * a * a
        case .cubeRoot: return a > 0 ? Self.cubeRoot(a) : .nan
        }
    }

    /// The cube root of a positive number, polished with a Newton step so ∛27 is exactly 3.
    static func cubeRoot(_ x: Double) -> Double {
        var r = exp10(log10(x) / 3)
        r -= (r * r * r - x) / (3 * r * r)
        return r
    }

    /// `x` to this operation's power.
    func raise(_ x: Double) -> Double { power == 3 ? x * x * x : x * x }
    /// This operation's root of `x`.
    func root(_ x: Double) -> Double { power == 3 ? Self.cubeRoot(x) : x.squareRoot() }

    /// A and C from either one, for the one-input rulers. Nil when there's no answer on a log
    /// scale (only numbers above 0).
    public func solve(keeping field: Field, _ value: Double) -> (a: Double, c: Double)? {
        guard isUnary, value.isFinite, value > 0 else { return nil }
        let result: (a: Double, c: Double)
        switch (isRoot, field) {
        case (false, .c): result = (root(value), value)    // A² = C, from C
        case (false, _): result = (value, raise(value))     // A² = C, from A
        case (true, .c): result = (raise(value), value)     // √A = C, from C
        case (true, _): result = (value, root(value))       // √A = C, from A
        }
        guard result.a.isFinite, result.c.isFinite, result.a > 0, result.c > 0 else { return nil }
        return result
    }

    /// All three values from any two of them, or nil when there's no answer on these scales
    /// (log scales only hold positive numbers).
    public func solve(keeping first: Field, _ x: Double, and second: Field, _ y: Double) -> (a: Double, b: Double, c: Double)? {
        var a: Double?, b: Double?, c: Double?
        for (field, value) in [(first, x), (second, y)] {
            switch field {
            case .a: a = value
            case .b: b = value
            case .c: c = value
            }
        }
        let result: (a: Double, b: Double, c: Double)
        switch self {
        case .addition:
            if let a, let b { result = (a, b, a + b) }
            else if let a, let c { result = (a, c - a, c) }
            else if let b, let c { result = (c - b, b, c) }
            else { return nil }
        case .subtraction:
            if let a, let b { result = (a, b, a - b) }
            else if let a, let c { result = (a, a - c, c) }
            else if let b, let c { result = (b + c, b, c) }
            else { return nil }
        case .multiplication:
            if let a, let b { result = (a, b, a * b) }
            else if let a, let c { result = (a, a == 0 ? .nan : c / a, c) }
            else if let b, let c { result = (b == 0 ? .nan : c / b, b, c) }
            else { return nil }
        case .division:
            if let a, let b { result = (a, b, b == 0 ? .nan : a / b) }
            else if let a, let c { result = (a, c == 0 ? .nan : a / c, c) }
            else if let b, let c { result = (b * c, b, c) }
            else { return nil }
        case .square, .squareRoot, .cube, .cubeRoot:
            guard let field = [first, second].first(where: { $0 != .b }),
                  let solved = solve(keeping: field, field == first ? x : y)
            else { return nil }
            return (solved.a, .nan, solved.c)
        }
        guard result.a.isFinite, result.b.isFinite, result.c.isFinite else { return nil }
        if scale == .logarithmic, !(result.a > 0 && result.b > 0 && result.c > 0) { return nil }
        return result
    }
}

/// A slide rule with two endless scales and a glass cursor with a hairline.
///
/// Physically it has two readings, kept in scale units: the value itself on a linear scale,
/// log₁₀ of it on a log scale. `shift` is the reading on the top scale right above the bottom
/// scale's index (its 0, or its 1). `cursor` is the reading on the bottom scale under the
/// hairline, with `shift + cursor` above it on the top scale. The operation decides what those
/// readings are called.
///
/// The one-input rulers (A², √A, A³, ∛A) keep both indexes lined up (`shift` is 0) and use a top scale
/// with two decades in the length of one: its reading is twice the bottom one, which squares.
/// Their scales move together, like the fixed scales on a real slide rule; only the glass changes
/// the values.
public struct SlideRule: Equatable, Sendable {
    public enum Handle: Equatable, Hashable, Sendable {
        /// Slides the top scale: `shift` changes, `cursor` stays.
        case top
        /// Slides the bottom scale under a fixed hairline: `shift` and `cursor` trade.
        case bottom
        /// Moves the glass: `cursor` changes, `shift` stays.
        case hairline
        /// Moves everything at once: nothing changes but the view.
        case all
    }

    public static let valueLimit: Double = 1_000_000_000
    /// On a log scale, from 10⁻¹² to 10¹².
    public static let decadeLimit: Double = 12
    public static let zoomRange: ClosedRange<Double> = 0.000_1...1_000_000

    public static func defaultZoom(for scale: ScaleKind) -> Double {
        scale == .linear ? 64 : 420
    }

    public var operation: Operation
    /// The top-scale reading above the bottom scale's index, in scale units.
    public var shift: Double
    /// The bottom-scale reading under the hairline, in scale units.
    public var cursor: Double
    /// The top-scale reading at the left edge of the view, in scale units.
    public var origin: Double
    /// Pixels per unit (linear) or per decade (log).
    public var pxPerUnit: Double

    public init(operation: Operation = .addition, shift: Double = 3, cursor: Double = 4, origin: Double = -1.5, pxPerUnit: Double = 64) {
        self.operation = operation
        self.shift = shift
        self.cursor = cursor
        self.origin = origin
        self.pxPerUnit = pxPerUnit
    }

    /// A ruler for `operation` showing `a`, `b` and `c`, or nil if they don't fit its scales.
    public init?(operation: Operation, a: Double, b: Double, c: Double) {
        self.init(operation: operation, shift: 0, cursor: 0, origin: 0, pxPerUnit: Self.defaultZoom(for: operation.scale))
        guard setValues(a: a, b: b, c: c) else { return nil }
    }

    public var scale: ScaleKind { operation.scale }

    /// A value from a reading in scale units.
    public func value(atReading u: Double) -> Double {
        scale == .linear ? u : exp10(u)
    }

    /// The reading in scale units for a value, or nil if the scale can't show it.
    public func reading(of value: Double) -> Double? {
        guard value.isFinite else { return nil }
        switch scale {
        case .linear: return value
        case .logarithmic: return value > 0 ? log10(value) : nil
        }
    }

    /// The top-scale reading under the hairline.
    public var hairlineReading: Double { shift + cursor }

    /// The top-scale reading under the hairline, in the top scale's own units.
    public var hairlineTopReading: Double { hairlineReading * operation.topScaleFactor }

    public var a: Double {
        switch operation {
        case .square, .cube: return value(atReading: cursor)
        case .squareRoot, .cubeRoot: return value(atReading: hairlineTopReading)
        default: return value(atReading: operation.readsResultUnderGlass ? shift : shift + cursor)
        }
    }
    public var b: Double { operation.isUnary ? .nan : value(atReading: cursor) }
    public var c: Double {
        switch operation {
        case .square, .cube: return value(atReading: hairlineTopReading)
        case .squareRoot, .cubeRoot: return value(atReading: cursor)
        default: return value(atReading: operation.readsResultUnderGlass ? shift + cursor : shift)
        }
    }

    public func value(_ field: Field) -> Double {
        switch field {
        case .a: return a
        case .b: return b
        case .c: return c
        }
    }

    /// Which value is read above the bottom scale's index, and which above the hairline.
    public var fieldAtBottomZero: Field { operation.readsResultUnderGlass ? .a : .c }
    public var fieldAtHairline: Field { operation.readsResultUnderGlass ? .c : .a }

    /// The value marked above the bottom scale's index, if any (the one-input rulers have none).
    public var indexField: Field? { operation.isUnary ? nil : fieldAtBottomZero }
    /// The values read under the glass, on the top and on the bottom scale.
    public var hairlineTopField: Field {
        switch operation {
        case .square, .cube: return .c
        case .squareRoot, .cubeRoot: return .a
        default: return fieldAtHairline
        }
    }
    public var hairlineBottomField: Field {
        switch operation {
        case .square, .cube: return .a
        case .squareRoot, .cubeRoot: return .c
        default: return .b
        }
    }

    // MARK: Geometry

    /// Screen position of a reading on the top scale.
    public func topX(_ reading: Double) -> Double { (reading - origin) * pxPerUnit }
    /// Screen position of a reading on the bottom scale.
    public func bottomX(_ reading: Double) -> Double { topX(reading + shift) }
    /// Where the top scale's index is; its ticks are laid out from here.
    public var topZeroX: Double { topX(0) }
    /// Where the bottom scale's index is.
    public var bottomZeroX: Double { topX(shift) }
    public var hairlineX: Double { topX(hairlineReading) }

    /// The visible reading range of the top scale for a view `width` wide.
    public func topRange(width: Double, margin: Double = 48) -> (Double, Double) {
        (origin - margin / pxPerUnit, origin + (width + margin) / pxPerUnit)
    }

    /// The visible range of the top scale in its own units, and its pixels per unit.
    public func topScaleRange(width: Double, margin: Double = 48) -> (lower: Double, upper: Double, pxPerUnit: Double) {
        let (lower, upper) = topRange(width: width, margin: margin)
        let factor = operation.topScaleFactor
        return (lower * factor, upper * factor, pxPerUnit / factor)
    }

    public func bottomRange(width: Double, margin: Double = 48) -> (Double, Double) {
        let (lower, upper) = topRange(width: width, margin: margin)
        return (lower - shift, upper - shift)
    }

    /// The ticks for one scale's reading range, relative to its index.
    public func ticks(from lower: Double, to upper: Double) -> [Tick] {
        switch scale {
        case .linear: return LinearScale.ticks(from: lower, to: upper, pxPerUnit: pxPerUnit)
        case .logarithmic: return LogScale.ticks(from: lower, to: upper, pxPerDecade: pxPerUnit)
        }
    }

    /// Tick ranges are rounded out to multiples of this, so the tick list only changes when a
    /// scale has slid a good distance.
    public var tickChunk: Double {
        switch scale {
        case .linear: return labelStep.value * 5
        case .logarithmic: return max(1, (600 / pxPerUnit).rounded(.up))
        }
    }

    // MARK: Snapping

    /// On a linear scale: the distance between labels.
    public var labelStep: Step { LinearScale.majorStep(pxPerUnit: pxPerUnit) }
    /// On a linear scale: dragged values land on the smallest tick that's drawn.
    public var snapStep: Step { labelStep.subdivision.step }

    /// The reading of the nearest tick, so whatever you can see you can hit.
    public func snap(_ reading: Double) -> Double {
        switch scale {
        case .linear: return snapStep.snap(reading)
        case .logarithmic: return LogScale.snap(reading, pxPerDecade: pxPerUnit)
        }
    }

    /// The next tick from `reading`: a small tick, or a labelled one when `large`.
    func step(from reading: Double, direction: Double, large: Bool) -> Double {
        switch scale {
        case .linear:
            return snapStep.snap(reading + (large ? labelStep.value : snapStep.value) * direction)
        case .logarithmic:
            return LogScale.step(from: reading, direction: direction, labelled: large, pxPerDecade: pxPerUnit)
        }
    }

    // MARK: Dragging

    /// The ruler after dragging `handle` by `dx` pixels, starting from `start`.
    ///
    /// Working from the state at the start of the drag keeps snapping steady: the values jump
    /// from one tick to the next, and the scale under the pointer follows them exactly.
    public static func dragging(_ handle: Handle, from start: SlideRule, by dx: Double) -> SlideRule {
        var ruler = start
        let du = dx / start.pxPerUnit
        if start.operation.isUnary {
            // The scales move together; only the glass changes the values.
            switch handle {
            case .hairline:
                ruler.cursor = start.clamp(start.snapInput(start.cursor + du))
            default:
                ruler.origin = start.origin - du
            }
            return ruler
        }
        switch handle {
        case .top:
            // The top scale moves right, so the reading above the bottom index gets smaller.
            ruler.shift = start.clamp(start.snap(start.shift - du))
            ruler.origin = start.origin - (start.shift - ruler.shift)
        case .bottom:
            ruler.shift = start.clamp(start.snap(start.shift + du))
            ruler.cursor = start.clamp(start.cursor - (ruler.shift - start.shift))
        case .hairline:
            ruler.cursor = start.clamp(start.snap(start.cursor + du))
        case .all:
            ruler.origin = start.origin - du
        }
        return ruler
    }

    /// For the one-input rulers: snaps the glass to the nearest tick on the scale A is read from.
    func snapInput(_ cursor: Double) -> Double {
        guard operation.readsInputOnTop else { return snap(cursor) }
        let factor = operation.topScaleFactor
        return LogScale.snap(cursor * factor, pxPerDecade: pxPerUnit / factor) / factor
    }

    /// For the one-input rulers: the glass moved to the next tick on the scale A is read from.
    func stepInput(from cursor: Double, direction: Double, large: Bool) -> Double {
        guard operation.readsInputOnTop else { return step(from: cursor, direction: direction, large: large) }
        let factor = operation.topScaleFactor
        return LogScale.step(from: cursor * factor, direction: direction, labelled: large, pxPerDecade: pxPerUnit / factor) / factor
    }

    /// One keyboard step for `handle`: `direction` is +1 or -1, `large` jumps to a labelled tick.
    public mutating func nudge(_ handle: Handle, direction: Double, large: Bool) {
        if operation.isUnary {
            if handle == .hairline {
                cursor = clamp(stepInput(from: cursor, direction: direction, large: large))
            } else {
                origin -= (large ? 1 : 0.1) * direction
            }
            return
        }
        switch handle {
        case .top:
            // Like dragging the top scale to the left by one tick: the shift grows.
            let newShift = clamp(step(from: shift, direction: direction, large: large))
            origin += newShift - shift
            shift = newShift
        case .bottom:
            let newShift = clamp(step(from: shift, direction: direction, large: large))
            cursor = clamp(cursor - (newShift - shift))
            shift = newShift
        case .hairline:
            cursor = clamp(step(from: cursor, direction: direction, large: large))
        case .all:
            origin -= (scale == .linear ? (large ? labelStep.value : snapStep.value) : (large ? 1 : 0.1)) * direction
        }
    }

    // MARK: Editing

    /// Sets one value from the equation. Typing A or B keeps the other of the two; typing C
    /// keeps A. Returns false, changing nothing, if the scales can't show the result.
    @discardableResult
    public mutating func set(_ field: Field, to value: Double) -> Bool {
        if operation.isUnary {
            guard let solved = operation.solve(keeping: field, value) else { return false }
            return setValues(a: solved.a, b: .nan, c: solved.c)
        }
        let solved: (a: Double, b: Double, c: Double)?
        switch field {
        case .a: solved = operation.solve(keeping: .a, value, and: .b, b)
        case .b: solved = operation.solve(keeping: .a, a, and: .b, value)
        case .c: solved = operation.solve(keeping: .a, a, and: .c, value)
        }
        guard let solved else { return false }
        return setValues(a: solved.a, b: solved.b, c: solved.c)
    }

    /// Places the scales so they read these values. Returns false, changing nothing, if they don't fit.
    @discardableResult
    mutating func setValues(a: Double, b: Double, c: Double) -> Bool {
        if operation.isUnary {
            // The value on the bottom scale sets the glass; the indexes stay lined up.
            guard let newCursor = reading(of: operation.isRoot ? c : a) else { return false }
            shift = 0
            cursor = clamp(newCursor)
            return true
        }
        let atIndex = operation.readsResultUnderGlass ? a : c
        guard let newCursor = reading(of: b), let newShift = reading(of: atIndex) else { return false }
        cursor = clamp(newCursor)
        shift = clamp(newShift)
        return true
    }

    // MARK: Switching

    /// What to hold on to when switching to another operation.
    public enum Keep: Equatable, Hashable, Sendable {
        /// Leave the scales where they are and read them the other way.
        case scales
        /// Keep two of the values and work out the third.
        case values(Field, Field)
        /// For a one-input ruler: keep one value and work out the other.
        case value(Field)

        public static let all: [Keep] = [.scales, .values(.a, .b), .values(.a, .c), .values(.b, .c)]
    }

    /// Whether `other` uses the very same pair of scales, so leaving them where they are makes
    /// sense: + and −, × and ÷, A² and √A, A³ and ∛A.
    func sameScales(as other: Operation) -> Bool {
        other.scale == scale && other.power == operation.power
    }

    /// The choices that make sense when switching to `operation`. Leaving the scales only works
    /// between rulers with the same kind of scales; a one-input ruler keeps one value; and coming
    /// from one, there's no B to keep.
    public func keepOptions(switchingTo target: Operation) -> [Keep] {
        var options: [Keep] = []
        if sameScales(as: target) { options.append(.scales) }
        if target.isUnary {
            options += [.value(.a), .value(.c)]
        } else if operation.isUnary {
            options.append(.values(.a, .c))
        } else {
            options += [.values(.a, .b), .values(.a, .c), .values(.b, .c)]
        }
        return options
    }

    /// This ruler switched to `operation`, holding on to `keep`, or nil if the values it keeps
    /// don't fit the new scales.
    public func switched(to operation: Operation, keeping keep: Keep) -> SlideRule? {
        var ruler = self
        ruler.operation = operation
        if operation.scale != scale {
            ruler.pxPerUnit = Self.defaultZoom(for: operation.scale)
        }
        switch keep {
        case .scales:
            return sameScales(as: operation) ? ruler : nil
        case let .value(field):
            guard let solved = operation.solve(keeping: field, value(field)),
                  ruler.setValues(a: solved.a, b: .nan, c: solved.c)
            else { return nil }
            return ruler
        case let .values(first, second):
            guard let solved = operation.solve(keeping: first, value(first), and: second, value(second)),
                  ruler.setValues(a: solved.a, b: solved.b, c: solved.c)
            else { return nil }
            return ruler
        }
    }

    // MARK: Viewport

    /// Zooms by `factor`, keeping the reading under `anchorX` in place.
    public mutating func zoom(by factor: Double, at anchorX: Double) {
        let anchored = origin + anchorX / pxPerUnit
        pxPerUnit = min(max(pxPerUnit * factor, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        origin = anchored - anchorX / pxPerUnit
    }

    /// Scrolls, and zooms out if needed, so both indexes and the hairline are on screen.
    public mutating func reveal(width: Double, margin: Double = 72, force: Bool = false) {
        guard width > margin * 2 else { return }
        let readings = [0, shift, hairlineReading]
        var lower = readings.min()!
        var upper = readings.max()!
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

    func clamp(_ reading: Double) -> Double {
        guard reading.isFinite else { return 0 }
        let limit = scale == .linear ? Self.valueLimit : Self.decadeLimit
        return min(max(reading, -limit), limit)
    }
}
