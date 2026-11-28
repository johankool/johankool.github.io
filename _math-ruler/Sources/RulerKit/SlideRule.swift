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

/// How a scale is drawn: which marks it has where.
public enum ScaleMarks: Equatable, Hashable, Sendable {
    case linear, logarithmic
    /// Angles in degrees, with steps like 15°, 30° and 90°.
    case degrees
    /// sin, cos or tan of the angle above.
    case trig(TrigFunction)
    /// Numbers above 1 at log(log x), for powers: a slide rule's LL scales.
    case logLog
    /// sinh, cosh or tanh of the number above.
    case hyperbolic(HyperbolicFunction)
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
    /// log A = C: A on the bottom log scale, and straight above it on a plain linear scale, its
    /// logarithm (base 10): how far along the log scale A sits, in decades.
    case logarithm
    /// 10ᴬ = C: the logarithm ruler read the other way, A on the linear top scale and C on the
    /// log scale below it.
    case exponential
    /// 1 / A = C: A on the bottom log scale, and straight above it the same log scale running
    /// backwards (a slide rule's CI scale): a factor up on one is the same factor down on the other.
    case reciprocal
    /// sin A = C: A in degrees on a linear top scale, and below it a sine scale that swings from
    /// −1 to 1 and back every 360°. Like the trig rulers below, it has no end in either direction.
    case sine
    /// cos A = C: the sine scale, 90° earlier.
    case cosine
    /// tan A = C: a tangent scale that runs off to huge numbers towards 90° and starts again
    /// every 180°.
    case tangent
    /// arcsin A = C: the sine ruler read the other way, A on the sine scale and the angle above
    /// it. Many angles have the same sine, so the glass stays between −90° and 90°.
    case arcsine
    /// arccos A = C: the angle between 0° and 180° whose cosine is A.
    case arccosine
    /// arctan A = C: the angle between −90° and 90° whose tangent is A.
    case arctangent
    /// ln A = C: like log A = C, with the top scale counting in powers of e instead of 10.
    case naturalLogarithm
    /// eᴬ = C: the natural logarithm ruler read the other way.
    case naturalExponential
    /// Aᴮ = C: A on a log-log scale above the bottom scale's 1, B under the glass on an ordinary
    /// log scale, and C right above it. Moving along by log B multiplies log A by B.
    case power
    /// log_B A = C: the same scales read the other way: the base B above the index, the exponent
    /// C under the glass, A above it.
    case logBase
    /// ᴮ√A = C: the same scales again: C is the base, so C to the power B is A.
    case root
    /// sinh A = C, cosh A = C and tanh A = C: A on a plain scale, the function's value below.
    case hyperbolicSine, hyperbolicCosine, hyperbolicTangent
    /// −A = C: a plain scale and the same scale running backwards.
    case negation
    /// A° = C rad: degrees below, radians above.
    case degreesToRadians
    /// π × A = C: a plain scale and above it one stretched by π.
    case piTimes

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
        case .logarithm: return "log"
        case .exponential: return "10"
        case .reciprocal: return "1 /"
        case .sine: return "sin"
        case .cosine: return "cos"
        case .tangent: return "tan"
        case .arcsine: return "arcsin"
        case .arccosine: return "arccos"
        case .arctangent: return "arctan"
        case .naturalLogarithm: return "ln"
        case .naturalExponential: return "e"
        case .power: return "^"
        case .logBase: return "log"
        case .root: return "\u{221A}"
        case .hyperbolicSine: return "sinh"
        case .hyperbolicCosine: return "cosh"
        case .hyperbolicTangent: return "tanh"
        case .negation: return "\u{2212}"
        case .degreesToRadians: return "rad"
        case .piTimes: return "\u{03C0} \u{00D7}"
        }
    }

    /// Whether the operation takes A and B (binary) or only A (unary).
    public var isUnary: Bool {
        switch self {
        case .addition, .subtraction, .multiplication, .division, .power, .logBase, .root: return false
        default: return true
        }
    }

    /// log A = C or ln A = C: a log scale, and above it how far along it A sits.
    public var isLogarithm: Bool { self == .logarithm || self == .naturalLogarithm }
    /// 10ᴬ = C or eᴬ = C: the logarithm rulers read the other way.
    public var isExponential: Bool { self == .exponential || self == .naturalExponential }
    /// The logarithm rulers' unit: 1 for base 10, ln 10 for base e (a decade is 2.3 powers of e).
    var logUnit: Double { self == .naturalLogarithm || self == .naturalExponential ? ln10 : 1 }

    /// Aᴮ = C or log_B A = C, on a log-log scale.
    public var isLogLog: Bool { self == .power || self == .logBase || self == .root }
    /// For the log-log rulers: which field is the base (on the log-log scale above the index), the
    /// exponent (on the bottom log scale under the glass), and the result (above the glass).
    var logLogRoles: (base: Field, exponent: Field, result: Field) {
        switch self {
        case .logBase: return (.b, .c, .a)
        case .root: return (.c, .b, .a)
        default: return (.a, .b, .c)
        }
    }

    public var hyperbolicFunction: HyperbolicFunction? {
        switch self {
        case .hyperbolicSine: return .sine
        case .hyperbolicCosine: return .cosine
        case .hyperbolicTangent: return .tangent
        default: return nil
        }
    }
    public var isHyperbolic: Bool { hyperbolicFunction != nil }

    /// For the rulers that multiply by a fixed number on plain scales: that number.
    var linearFactor: Double? {
        switch self {
        case .negation: return -1
        case .degreesToRadians: return Double.pi / 180
        case .piTimes: return Double.pi
        default: return nil
        }
    }

    /// Whether the glass steps through angles: 15°, 30°, 45°.
    var usesAngleSteps: Bool { isTrig || self == .degreesToRadians }

    /// sin, cos or tan: an angle in degrees on top, the function's value below.
    public var isTrig: Bool { trigFunction != nil }

    /// arcsin, arccos or arctan: the trig scales read the other way, an angle from a value.
    public var isInverseTrig: Bool { self == .arcsine || self == .arccosine || self == .arctangent }

    /// The field that holds an angle in degrees, if any.
    public var angleField: Field? {
        if isInverseTrig { return .c }
        return isTrig || self == .degreesToRadians ? .a : nil
    }

    /// For the inverse trig rulers: where a calculator's answer lies (the principal value). Every
    /// value has many angles, and these ranges hold exactly one of each. The glass can go
    /// anywhere; typing A with nothing else to go by gives the angle in here.
    public var principalRange: ClosedRange<Double>? {
        switch self {
        case .arcsine, .arctangent: return -90...90
        case .arccosine: return 0...180
        default: return nil
        }
    }

    public var trigFunction: TrigFunction? {
        switch self {
        case .sine, .arcsine: return .sine
        case .cosine, .arccosine: return .cosine
        case .tangent, .arctangent: return .tangent
        default: return nil
        }
    }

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
        case .logarithm: return "log " + a + " = " + c
        case .reciprocal: return "1 / " + a + " = " + c
        case .sine, .cosine, .tangent:
            // A number of degrees gets its degree sign; the letter doesn't.
            return symbol + " " + a + (NumberFormat.same(a, "A") ? "" : "\u{00B0}") + " = " + c
        case .arcsine, .arccosine, .arctangent:
            return symbol + " " + a + " = " + c + (NumberFormat.same(c, "C") ? "" : "\u{00B0}")
        case .exponential:
            // The letter A has a superscript form; numbers are written with a caret.
            // (Byte-wise comparison: String == would pull Unicode tables into the wasm.)
            return (NumberFormat.same(a, "A") ? "10\u{1D2C}" : "10^" + a) + " = " + c
        case .naturalLogarithm: return "ln " + a + " = " + c
        case .naturalExponential: return (NumberFormat.same(a, "A") ? "e\u{1D2C}" : "e^" + a) + " = " + c
        case .power:
            if NumberFormat.same(a, "A") && NumberFormat.same(b, "B") { return "A\u{1D2E} = C" }
            return a + "^" + b + " = " + c
        case .logBase: return "log_" + b + " " + a + " = " + c
        case .root:
            if NumberFormat.same(a, "A") && NumberFormat.same(b, "B") { return "\u{1D2E}\u{221A}A = C" }
            return a + "^(1/" + b + ") = " + c
        case .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent: return symbol + " " + a + " = " + c
        case .negation:
            // −(−3), not −−3.
            let negative = a.utf8.first == UInt8(ascii: "-") || a.utf8.starts(with: "\u{2212}".utf8)
            return "\u{2212}" + (negative ? "(" + a + ")" : a) + " = " + c
        case .degreesToRadians: return a + "\u{00B0} = " + c + " rad"
        case .piTimes: return "\u{03C0} \u{00D7} " + a + " = " + c
        default: return a + " " + symbol + " " + b + " = " + c
        }
    }

    /// The formula as a name, like "A + B = C".
    public var title: String { written(a: "A", b: "B", c: "C") }

    public var scale: ScaleKind {
        switch self {
        case .addition, .subtraction, .sine, .cosine, .tangent, .arcsine, .arccosine, .arctangent,
             .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent, .negation, .degreesToRadians, .piTimes:
            return .linear
        default:
            return .logarithmic
        }
    }

    /// The kind of the top scale: the same as the bottom one, except for log A = C, which reads
    /// the logarithm off a plain linear scale.
    public var topScale: ScaleKind { isLogarithm || isExponential ? .linear : scale }

    /// How the top scale is drawn.
    public var topMarks: ScaleMarks {
        if isTrig { return .degrees }
        if isLogLog { return .logLog }
        return topScale == .linear ? .linear : .logarithmic
    }

    /// How the bottom scale is drawn.
    public var bottomMarks: ScaleMarks {
        if let trigFunction { return .trig(trigFunction) }
        if let hyperbolicFunction { return .hyperbolic(hyperbolicFunction) }
        if self == .degreesToRadians { return .degrees }
        return scale == .linear ? .linear : .logarithmic
    }

    /// Pixels per unit to start from: per number, per decade, or for the trig rulers per degree,
    /// so a quarter turn takes a good part of the screen.
    public var defaultZoom: Double {
        if usesAngleSteps { return 4 }
        return SlideRule.defaultZoom(for: scale)
    }

    /// How many top-scale units fit in one bottom-scale unit: 2 for the squares scale, which
    /// packs two decades into the length of one, 3 for the cubes scale, and −1 for the reciprocal
    /// scale, which runs backwards.
    public var topScaleFactor: Double {
        if self == .reciprocal { return -1 }
        if let linearFactor { return linearFactor }
        if isLogarithm || isExponential { return logUnit }
        return Double(power)
    }

    /// Whether C is read under the glass (adding, multiplying) or at the bottom scale's index
    /// (subtracting, dividing: the same moves, read backwards).
    var readsResultUnderGlass: Bool { self == .addition || self == .multiplication }

    /// For one-input rulers: whether A is read on the top scale (√A) or the bottom one (A²).
    var readsInputOnTop: Bool { isRoot || isExponential }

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
        case .logarithm: return a > 0 ? log10(a) : .nan
        case .exponential: return exp10(a)
        case .reciprocal: return 1 / a
        case .sine: return Trig.sin(degrees: a)
        case .cosine: return Trig.cos(degrees: a)
        case .tangent: return Trig.tan(degrees: a)
        case .arcsine: return Trig.asin(degrees: a)
        case .arccosine: return a.magnitude <= 1 ? 90 - Trig.asin(degrees: a) : .nan
        case .arctangent: return Trig.atan(degrees: a)
        case .naturalLogarithm: return a > 0 ? ln(a) : .nan
        case .naturalExponential: return c_exp(a)
        case .power: return a > 0 ? c_pow(a, b) : .nan
        case .logBase: return a > 0 && b > 0 && b != 1 ? log10(a) / log10(b) : .nan
        case .root: return a > 0 && b != 0 ? c_pow(a, 1 / b) : .nan
        case .hyperbolicSine: return Hyperbolic.sinh(a)
        case .hyperbolicCosine: return Hyperbolic.cosh(a)
        case .hyperbolicTangent: return Hyperbolic.tanh(a)
        case .negation, .degreesToRadians, .piTimes: return a * (linearFactor ?? 1)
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
        // arctan ±∞ is ±90°: the one infinite value a ruler takes.
        if self == .arctangent && field == .a && value.isInfinite { return (value, value > 0 ? 90 : -90) }
        guard isUnary, value.isFinite else { return nil }
        if isInverseTrig {
            if field == .a {
                let angle = apply(value, .nan)
                return angle.isNaN ? nil : (value, angle)
            }
            // Any angle the ruler reaches.
            guard value.magnitude <= SlideRule.valueLimit else { return nil }
            return (Self.trigValue(trigFunction!, value), value)
        }
        if isTrig {
            if field == .c {
                guard let a = angle(for: value, near: 0) else { return nil }
                return (a, apply(a, .nan))
            }
            // Any angle the ruler reaches; tan 90° has no value, but the glass can still be there.
            guard value.magnitude <= SlideRule.valueLimit else { return nil }
            return (value, apply(value, .nan))
        }
        if let function = hyperbolicFunction {
            let limit = HyperbolicScale.inputLimit
            if field == .a {
                guard value.magnitude <= limit else { return nil }
                return (value, apply(value, .nan))
            }
            let a: Double
            switch function {
            case .sine: a = Hyperbolic.asinh(value)
            case .cosine: a = Hyperbolic.acosh(value)
            case .tangent: a = Hyperbolic.atanh(value)
            }
            guard a.isFinite, a.magnitude <= limit else { return nil }
            return (a, value)
        }
        if let k = linearFactor {
            let a = field == .a ? value : value / k
            guard a.magnitude <= SlideRule.valueLimit else { return nil }
            return (a, a * k)
        }
        let unit = logUnit
        if isLogarithm {
            // A must be above 0; its logarithm C can be anything the ruler reaches.
            if field == .c {
                guard value.magnitude <= SlideRule.decadeLimit * unit else { return nil }
                return (exp10(value / unit), value)
            }
            guard value > 0 else { return nil }
            return (value, apply(value, .nan))
        }
        if isExponential {
            // A can be anything the ruler reaches; the result is always above 0.
            if field == .a {
                guard value.magnitude <= SlideRule.decadeLimit * unit else { return nil }
                return (value, unit == 1 ? exp10(value) : c_exp(value))
            }
            guard value > 0 else { return nil }
            return (log10(value) * unit, value)
        }
        guard value > 0 else { return nil }
        if self == .reciprocal {
            // Its own inverse: A = 1 / C just as C = 1 / A.
            let other = 1 / value
            let solved = field == .c ? (a: other, c: value) : (a: value, c: other)
            guard solved.a.isFinite, solved.c.isFinite, solved.a > 0, solved.c > 0 else { return nil }
            return solved
        }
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

    /// sin, cos or tan of an angle, with the tangent's asymptotes as ∞ (at 90°, 450°…) and −∞
    /// (at −90°, 270°…), the values it runs off to from inside arctan's range.
    static func trigValue(_ function: TrigFunction, _ degrees: Double) -> Double {
        switch function {
        case .sine: return Trig.sin(degrees: degrees)
        case .cosine: return Trig.cos(degrees: degrees)
        case .tangent:
            let t = Trig.tan(degrees: degrees)
            guard t.isNaN, degrees.isFinite else { return t }
            return Trig.reduce(degrees, 360) < 180 ? .infinity : -.infinity
        }
    }

    /// A simple first equation for this ruler, to start fresh from.
    public var example: (a: Double, b: Double, c: Double) {
        let a: Double, b: Double
        switch self {
        case .addition: (a, b) = (3, 4)
        case .subtraction: (a, b) = (7, 4)
        case .multiplication: (a, b) = (2, 3)
        case .division: (a, b) = (6, 3)
        case .power: (a, b) = (2, 10)
        case .logBase: (a, b) = (8, 2)
        case .root: (a, b) = (8, 3)
        case .square, .cube: (a, b) = (3, .nan)
        case .squareRoot: (a, b) = (9, .nan)
        case .cubeRoot: (a, b) = (27, .nan)
        case .logarithm: (a, b) = (100, .nan)
        case .exponential: (a, b) = (2, .nan)
        case .naturalLogarithm: (a, b) = (10, .nan)
        case .naturalExponential, .hyperbolicSine, .hyperbolicCosine: (a, b) = (1, .nan)
        case .reciprocal: (a, b) = (4, .nan)
        case .sine: (a, b) = (30, .nan)
        case .cosine: (a, b) = (60, .nan)
        case .tangent: (a, b) = (45, .nan)
        case .arcsine, .arccosine, .hyperbolicTangent: (a, b) = (0.5, .nan)
        case .arctangent: (a, b) = (1, .nan)
        case .negation: (a, b) = (3, .nan)
        case .degreesToRadians: (a, b) = (180, .nan)
        case .piTimes: (a, b) = (2, .nan)
        }
        if isUnary {
            return (a, .nan, solve(keeping: .a, a)?.c ?? .nan)
        }
        return (a, b, solve(keeping: .a, a, and: .b, b)?.c ?? .nan)
    }

    /// For the trig rulers: the angle nearest to `near` whose sin, cos or tan is `value`, or nil
    /// if there's none (a sine above 1).
    public func angle(for value: Double, near: Double) -> Double? {
        guard let function = trigFunction else { return nil }
        if function == .tangent && value.isInfinite {
            // The asymptotes: ∞ at 90° + 360°·k, −∞ at −90° + 360°·k.
            // On a tie, the one closer to 0°: the calculator's answer.
            let base: Double = value > 0 ? 90 : -90
            let k = ((near - base) / 360).rounded(.down)
            let below = base + k * 360, above = below + 360
            let (d1, d2) = ((near - below).magnitude, (above - near).magnitude)
            if (d1 - d2).magnitude < 1e-9 { return below.magnitude <= above.magnitude ? below : above }
            return d1 < d2 ? below : above
        }
        guard value.isFinite else { return nil }
        // The angles that give `value` come in families, every 360° (or 180° for tan).
        let families: [(base: Double, period: Double)]
        switch function {
        case .sine:
            guard value.magnitude <= 1 else { return nil }
            let base = Trig.asin(degrees: value)
            families = [(base, 360), (180 - base, 360)]
        case .cosine:
            guard value.magnitude <= 1 else { return nil }
            let base = 90 - Trig.asin(degrees: value)
            families = [(base, 360), (-base, 360)]
        case .tangent:
            families = [(Trig.atan(degrees: value), 180)]
        }
        var best: Double?
        for family in families {
            let k = ((near - family.base) / family.period).rounded()
            for offset in [-1.0, 0, 1] {
                let candidate = Trig.clean(family.base + (k + offset) * family.period, tolerance: 1e-9)
                if best == nil || (candidate - near).magnitude < (best! - near).magnitude - 1e-9 {
                    best = candidate
                }
            }
        }
        guard let best, best.magnitude <= SlideRule.valueLimit else { return nil }
        return best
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
        case .power, .logBase, .root:
            // In roles: base ^ exponent = result.
            let roles = logLogRoles
            func get(_ f: Field) -> Double? { f == .a ? a : (f == .b ? b : c) }
            var base = get(roles.base), exponent = get(roles.exponent), res = get(roles.result)
            if let base, let exponent { res = c_pow(base, exponent) }
            else if let base, let res { exponent = base == 1 ? .nan : log10(res) / log10(base) }
            else if let exponent, let res { base = exponent == 0 ? .nan : c_pow(res, 1 / exponent) }
            // Above 1 on the LL scale or below 1 on the LL0 scale: a power stays on its side of 1.
            guard let base, let exponent, let res, base > 0, base != 1, exponent > 0, res > 0, res != 1,
                  res.isFinite, (base > 1) == (res > 1) else { return nil }
            var values: [Double] = [0, 0, 0]
            for (f, v) in [(roles.base, base), (roles.exponent, exponent), (roles.result, res)] {
                values[f == .a ? 0 : (f == .b ? 1 : 2)] = v
            }
            result = (values[0], values[1], values[2])
        default:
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
    /// For the log-log rulers: whether the top scale is the LL0 scale, for numbers below 1.
    public var belowOne = false

    public init(operation: Operation = .addition, shift: Double = 3, cursor: Double = 4, origin: Double = -1.5, pxPerUnit: Double = 64) {
        self.operation = operation
        self.shift = shift
        self.cursor = cursor
        self.origin = origin
        self.pxPerUnit = pxPerUnit
    }

    /// A ruler for `operation` showing `a`, `b` and `c`, or nil if they don't fit its scales.
    public init?(operation: Operation, a: Double, b: Double, c: Double) {
        self.init(operation: operation, shift: 0, cursor: 0, origin: 0, pxPerUnit: operation.defaultZoom)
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

    /// For the log-log rulers: a value by its role.
    func logLogValue(_ field: Field) -> Double {
        let roles = operation.logLogRoles
        if field == roles.base { return LogLogScale.value(shift, belowOne: belowOne) }
        if field == roles.exponent { return exp10(cursor) }
        return LogLogScale.value(shift + cursor, belowOne: belowOne)
    }

    public var a: Double {
        if operation.isLogLog { return logLogValue(.a) }
        switch operation {
        case .square, .cube, .logarithm, .reciprocal, .sine, .cosine, .tangent, .naturalLogarithm,
             .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent, .negation, .degreesToRadians, .piTimes:
            return value(atReading: cursor)
        case .arcsine: return Trig.sin(degrees: cursor)
        case .arccosine: return Trig.cos(degrees: cursor)
        case .arctangent: return Operation.trigValue(.tangent, cursor)
        case .exponential, .naturalExponential: return hairlineTopReading // A is read on the linear top scale as is
        case .squareRoot, .cubeRoot: return value(atReading: hairlineTopReading)
        default: return value(atReading: operation.readsResultUnderGlass ? shift : shift + cursor)
        }
    }
    public var b: Double {
        if operation.isLogLog { return logLogValue(.b) }
        return operation.isUnary ? .nan : value(atReading: cursor)
    }
    public var c: Double {
        if operation.isLogLog { return logLogValue(.c) }
        switch operation {
        case .square, .cube, .reciprocal, .negation, .degreesToRadians, .piTimes: return value(atReading: hairlineTopReading)
        case .squareRoot, .cubeRoot: return value(atReading: cursor)
        case .logarithm, .naturalLogarithm: return hairlineTopReading // the linear top scale reads the logarithm as is
        case .exponential, .naturalExponential: return value(atReading: cursor)
        case .sine, .cosine, .tangent, .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent: return operation.apply(cursor, .nan)
        case .arcsine, .arccosine, .arctangent: return cursor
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
    public var fieldAtBottomZero: Field {
        if operation.isLogLog { return operation.logLogRoles.base }
        return operation.readsResultUnderGlass ? .a : .c
    }
    public var fieldAtHairline: Field {
        if operation.isLogLog { return operation.logLogRoles.result }
        return operation.readsResultUnderGlass ? .c : .a
    }

    /// The value marked above the bottom scale's index, if any (the one-input rulers have none).
    public var indexField: Field? { operation.isUnary ? nil : fieldAtBottomZero }
    /// The values read under the glass, on the top and on the bottom scale.
    public var hairlineTopField: Field {
        switch operation {
        case .square, .cube, .logarithm, .reciprocal, .arcsine, .arccosine, .arctangent,
             .naturalLogarithm, .negation, .degreesToRadians, .piTimes: return .c
        case .squareRoot, .cubeRoot, .exponential, .sine, .cosine, .tangent,
             .naturalExponential, .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent: return .a
        default: return fieldAtHairline
        }
    }
    public var hairlineBottomField: Field {
        switch operation {
        case .square, .cube, .logarithm, .reciprocal, .arcsine, .arccosine, .arctangent,
             .naturalLogarithm, .negation, .degreesToRadians, .piTimes: return .a
        case .squareRoot, .cubeRoot, .exponential, .sine, .cosine, .tangent,
             .naturalExponential, .hyperbolicSine, .hyperbolicCosine, .hyperbolicTangent: return .c
        default: return operation.isLogLog ? operation.logLogRoles.exponent : .b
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

    /// The visible range of the top scale in its own units, its pixels per unit, and whether it
    /// runs backwards (its ticks are then drawn mirrored around its index).
    public func topScaleRange(width: Double, margin: Double = 48) -> (lower: Double, upper: Double, pxPerUnit: Double, mirrored: Bool) {
        let (lower, upper) = topRange(width: width, margin: margin)
        let factor = operation.topScaleFactor
        let ends = (lower * factor, upper * factor)
        return (min(ends.0, ends.1), max(ends.0, ends.1), pxPerUnit / factor.magnitude, factor < 0)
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
        if operation.usesAngleSteps { return AngleScale.snap(reading, pxPerDegree: pxPerUnit) }
        switch scale {
        case .linear: return snapStep.snap(reading)
        case .logarithmic: return LogScale.snap(reading, pxPerDecade: pxPerUnit)
        }
    }

    /// The next tick from `reading`: a small tick, or a labelled one when `large`.
    func step(from reading: Double, direction: Double, large: Bool) -> Double {
        if operation.usesAngleSteps {
            let step = large ? AngleScale.labelStep(pxPerDegree: pxPerUnit) : AngleScale.snapStep(pxPerDegree: pxPerUnit)
            return AngleScale.snap(reading + step * direction, pxPerDegree: pxPerUnit)
        }
        switch scale {
        case .linear:
            return snapStep.snap(reading + (large ? labelStep.value : snapStep.value) * direction)
        case .logarithmic:
            return LogScale.step(from: reading, direction: direction, labelled: large, pxPerDecade: pxPerUnit)
        }
    }

    /// Where the scales slide to: on the log-log rulers the top reading above the index is on
    /// the log-log scale, so it snaps to that scale's marks.
    func snapShift(_ reading: Double) -> Double {
        operation.isLogLog ? LogLogScale.snap(reading, pxPerDecade: pxPerUnit, belowOne: belowOne) : snap(reading)
    }

    func stepShift(from reading: Double, direction: Double, large: Bool) -> Double {
        operation.isLogLog
            ? LogLogScale.step(from: reading, direction: direction, labelled: large, pxPerDecade: pxPerUnit, belowOne: belowOne)
            : step(from: reading, direction: direction, large: large)
    }

    /// For the log-log rulers: switches between the LL scale (above 1) and the LL0 scale (below
    /// 1). Everything stays where it is, so the base and the result turn into their reciprocals:
    /// 2³ = 8 becomes 0.5³ = 0.125.
    public mutating func flipBranch() {
        guard operation.isLogLog else { return }
        belowOne.toggle()
    }

    /// Keeps the log-log scale's readings, above the index and above the glass, on that scale.
    mutating func limitLogLog() {
        guard operation.isLogLog else { return }
        shift = min(max(shift, LogLogScale.lowest), LogLogScale.highest)
        cursor = min(max(cursor, LogLogScale.lowest - shift), LogLogScale.highest - shift)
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
            ruler.shift = start.clamp(start.snapShift(start.shift - du))
            ruler.origin = start.origin - (start.shift - ruler.shift)
        case .bottom:
            ruler.shift = start.clamp(start.snapShift(start.shift + du))
            ruler.cursor = start.clamp(start.cursor - (ruler.shift - start.shift))
        case .hairline:
            ruler.cursor = start.clamp(start.snap(start.cursor + du))
        case .all:
            ruler.origin = start.origin - du
        }
        ruler.limitLogLog()
        return ruler
    }

    /// For the one-input rulers: snaps the glass to the nearest tick on the scale A is read from.
    func snapInput(_ cursor: Double) -> Double {
        if operation.isInverseTrig, let function = operation.trigFunction {
            return TrigScale.snap(function, cursor, pxPerDegree: pxPerUnit)
        }
        guard operation.readsInputOnTop else { return snap(cursor) }
        let factor = operation.topScaleFactor
        if operation.topScale == .linear {
            let step = LinearScale.majorStep(pxPerUnit: pxPerUnit / factor).subdivision.step
            return step.snap(cursor * factor) / factor
        }
        return LogScale.snap(cursor * factor, pxPerDecade: pxPerUnit / factor) / factor
    }

    /// For the one-input rulers: the glass moved to the next tick on the scale A is read from.
    func stepInput(from cursor: Double, direction: Double, large: Bool) -> Double {
        if operation.isInverseTrig, let function = operation.trigFunction {
            return TrigScale.step(function, from: cursor, direction: direction, labelled: large, pxPerDegree: pxPerUnit)
        }
        guard operation.readsInputOnTop else { return step(from: cursor, direction: direction, large: large) }
        let factor = operation.topScaleFactor
        if operation.topScale == .linear {
            let label = LinearScale.majorStep(pxPerUnit: pxPerUnit / factor)
            let small = label.subdivision.step
            let reading = small.snap(cursor * factor + (large ? label.value : small.value) * direction)
            return reading / factor
        }
        return LogScale.step(from: cursor * factor, direction: direction, labelled: large, pxPerDecade: pxPerUnit / factor) / factor
    }

    /// One keyboard step for `handle`: `direction` is +1 or -1, `large` jumps to a labelled tick.
    public mutating func nudge(_ handle: Handle, direction: Double, large: Bool) {
        if operation.isUnary {
            if handle == .hairline {
                cursor = clamp(stepInput(from: cursor, direction: direction, large: large))
            } else {
                origin -= panStep(large: large) * direction
            }
            return
        }
        switch handle {
        case .top:
            // Like dragging the top scale to the left by one tick: the shift grows.
            let newShift = clamp(stepShift(from: shift, direction: direction, large: large))
            origin += newShift - shift
            shift = newShift
        case .bottom:
            let newShift = clamp(stepShift(from: shift, direction: direction, large: large))
            cursor = clamp(cursor - (newShift - shift))
            shift = newShift
        case .hairline:
            cursor = clamp(step(from: cursor, direction: direction, large: large))
        case .all:
            origin -= panStep(large: large) * direction
        }
        limitLogLog()
    }

    /// How far one key press moves the view.
    func panStep(large: Bool) -> Double {
        if operation.usesAngleSteps {
            return large ? AngleScale.labelStep(pxPerDegree: pxPerUnit) : AngleScale.snapStep(pxPerDegree: pxPerUnit)
        }
        return scale == .linear ? (large ? labelStep.value : snapStep.value) : (large ? 1 : 0.1)
    }

    // MARK: Editing

    /// Sets one value from the equation. Typing A or B keeps the other of the two; typing C
    /// keeps A. Returns false, changing nothing, if the scales can't show the result.
    @discardableResult
    public mutating func set(_ field: Field, to value: Double) -> Bool {
        if operation.isTrig, let angleField = operation.angleField, field != angleField {
            // Many angles give the same value: take the one nearest to where the glass is.
            guard let angle = operation.angle(for: value, near: self.value(angleField)) else { return false }
            return operation.isInverseTrig ? setValues(a: value, b: .nan, c: angle) : setValues(a: angle, b: .nan, c: value)
        }
        if operation == .hyperbolicCosine && field == .c {
            // Two inputs have each cosh: stay on the side the glass is on.
            guard let solved = operation.solve(keeping: .c, value) else { return false }
            return setValues(a: a < 0 ? -solved.a : solved.a, b: .nan, c: value)
        }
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
        if operation.isTrig || operation.isHyperbolic {
            // The glass sits at the angle (or the number) on the plain top scale.
            let angle = operation.isInverseTrig ? c : a
            guard angle.isFinite else { return false }
            shift = 0
            cursor = clamp(angle)
            return true
        }
        if operation.isUnary {
            // The value on the bottom scale sets the glass; the indexes stay lined up.
            guard let newCursor = reading(of: operation.readsInputOnTop ? c : a) else { return false }
            shift = 0
            cursor = clamp(newCursor)
            return true
        }
        if operation.isLogLog {
            let roles = operation.logLogRoles
            func get(_ f: Field) -> Double { f == .a ? a : (f == .b ? b : c) }
            let base = get(roles.base), exponent = get(roles.exponent)
            guard base > 0, base != 1, exponent > 0 else { return false }
            let newShift = LogLogScale.position(base), newCursor = log10(exponent)
            let top = newShift + newCursor
            guard newShift >= LogLogScale.lowest, newShift <= LogLogScale.highest,
                  top >= LogLogScale.lowest, top <= LogLogScale.highest + 1e-9 else { return false }
            shift = newShift
            cursor = newCursor
            belowOne = base < 1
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
        /// Keep nothing: start from the new ruler's own example. Always possible.
        case fresh

        public static let all: [Keep] = [.scales, .values(.a, .b), .values(.a, .c), .values(.b, .c)]
    }

    /// Whether `other` uses the very same pair of scales, so leaving them where they are makes
    /// sense: + and −, × and ÷, A² and √A, A³ and ∛A.
    func sameScales(as other: Operation) -> Bool {
        other.scale == scale && other.topScale == operation.topScale
            && other.topMarks == operation.topMarks && other.bottomMarks == operation.bottomMarks
            && other.topScaleFactor == operation.topScaleFactor && other.isUnary == operation.isUnary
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
        options.append(.fresh)
        return options
    }

    /// This ruler switched to `operation`, holding on to `keep`, or nil if the values it keeps
    /// don't fit the new scales.
    public func switched(to operation: Operation, keeping keep: Keep) -> SlideRule? {
        var ruler = self
        ruler.operation = operation
        if operation.defaultZoom != self.operation.defaultZoom {
            ruler.pxPerUnit = operation.defaultZoom
        }
        switch keep {
        case .fresh:
            let example = operation.example
            return SlideRule(operation: operation, a: example.a, b: example.b, c: example.c)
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
        if operation.isHyperbolic {
            return min(max(reading, -HyperbolicScale.inputLimit), HyperbolicScale.inputLimit)
        }
        let limit = scale == .linear ? Self.valueLimit : Self.decadeLimit
        return min(max(reading, -limit), limit)
    }
}
