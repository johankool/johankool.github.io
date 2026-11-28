import Testing
@testable import RulerKit

@Suite struct AdditionTests {
    let start = SlideRule(shift: 3, cursor: 4, origin: -1, pxPerUnit: 64)

    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 }

    @Test func geometry() {
        #expect(start.c == 7)
        #expect(start.bottomZeroX == start.topX(3))
        // The hairline reads B on the bottom scale and C on the top scale.
        #expect(start.bottomX(start.b) == start.hairlineX)
        #expect(start.topX(start.c) == start.hairlineX)
    }

    @Test func draggingTopChangesAKeepsB() {
        let r = SlideRule.dragging(.top, from: start, by: 64 * 2)
        #expect(r.a == 1)
        #expect(r.b == 4)
        #expect(r.c == 5)
        // The top scale moved right by exactly two units; the bottom scale stayed.
        #expect(close(r.topZeroX, start.topZeroX + 128))
        #expect(close(r.bottomZeroX, start.bottomZeroX))
        #expect(close(r.hairlineX, start.hairlineX))
    }

    @Test func draggingBottomKeepsC() {
        let r = SlideRule.dragging(.bottom, from: start, by: 64 * 2)
        #expect(r.a == 5)
        #expect(r.b == 2)
        #expect(r.c == 7)
        #expect(close(r.topZeroX, start.topZeroX))
        #expect(close(r.bottomZeroX, start.bottomZeroX + 128))
        #expect(close(r.hairlineX, start.hairlineX))
    }

    @Test func draggingHairlineChangesBAndC() {
        let r = SlideRule.dragging(.hairline, from: start, by: -64 * 5)
        #expect(r.a == 3)
        #expect(r.b == -1)
        #expect(r.c == 2)
    }

    @Test func draggingAllOnlyPans() {
        let r = SlideRule.dragging(.all, from: start, by: 100)
        #expect(r.a == 3 && r.b == 4)
        #expect(close(r.origin, start.origin - 100.0 / 64))
        #expect(close(r.hairlineX, start.hairlineX + 100))
    }

    @Test func draggingSnapsToTheSmallestVisibleTick() {
        // At 64 px per unit the labels are whole numbers with tenths in between.
        #expect(start.snapStep == Step(mantissa: 1, exponent: -1))
        let r = SlideRule.dragging(.hairline, from: start, by: 64 * 1.43)
        #expect(r.b == 5.4)
        #expect(NumberFormat.format(r.c) == "8.4")
        let s = SlideRule.dragging(.bottom, from: start, by: 64 * 0.26)
        #expect(s.a == 3.3)
        #expect(close(s.b, 3.7))
        #expect(close(s.c, 7))
    }

    @Test func snapStepFollowsTheTicks() {
        var r = start
        r.pxPerUnit = 640 // labels every 0.1, ticks every 0.01
        #expect(r.snapStep == Step(mantissa: 1, exponent: -2))
        #expect(SlideRule.dragging(.hairline, from: r, by: 640 * 0.333).b == 4.33)
        r.pxPerUnit = 40 // labels every 2, ticks every 0.5
        #expect(r.snapStep == Step(mantissa: 5, exponent: -1))
        #expect(SlideRule.dragging(.hairline, from: r, by: 40 * 0.8).b == 5)
        r.pxPerUnit = 20 // labels every 5, ticks every 1
        #expect(r.snapStep == Step(mantissa: 1, exponent: 0))
        #expect(SlideRule.dragging(.hairline, from: r, by: 20 * 2.4).b == 6)
    }

    @Test func snapIsExactForDecimals() {
        let tenth = Step(mantissa: 1, exponent: -1)
        #expect(tenth.snap(5.43) == 5.4)
        #expect(tenth.snap(0.1 + 0.2) == 0.3)
        #expect(Step(mantissa: 5, exponent: -1).snap(2.7) == 2.5)
    }

    @Test func editing() {
        var r = start
        r.set(.a, to: 10)
        #expect(r.b == 4 && r.c == 14)
        r.set(.b, to: -2)
        #expect(r.c == 8)
        r.set(.c, to: 1)
        #expect(r.a == 10 && r.b == -9)
    }

    @Test func nudge() {
        var r = start
        r.nudge(.hairline, direction: 1, large: false)
        #expect(r.b == 4.1)
        r.nudge(.hairline, direction: 1, large: true)
        #expect(r.b == 5.1)
        r.nudge(.bottom, direction: 1, large: true)
        #expect(r.a == 4 && close(r.b, 4.1) && close(r.c, 8.1))
        r.nudge(.top, direction: -1, large: false)
        #expect(r.a == 3.9 && close(r.c, 8))
    }

    @Test func zoomKeepsAnchor() {
        var r = start
        let before = r.origin + 200 / r.pxPerUnit
        r.zoom(by: 2, at: 200)
        #expect(r.pxPerUnit == 128)
        #expect(close(r.origin + 200 / r.pxPerUnit, before))
    }

    @Test func revealBringsEverythingOnScreen() {
        var r = start
        r.set(.b, to: 500)
        r.reveal(width: 800)
        for value in [0, r.a, r.c] {
            let x = r.topX(value)
            #expect(x >= 71 && x <= 729)
        }
    }
}

@Suite struct SubtractionTests {
    // The same scales as 3 + 4 = 7, read as 7 − 4 = 3.
    let start = SlideRule(operation: .subtraction, shift: 3, cursor: 4, origin: -1, pxPerUnit: 64)

    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 }

    @Test func readings() {
        #expect(start.a == 7 && start.b == 4 && start.c == 3)
        #expect(start.fieldAtBottomZero == .c)
        #expect(start.fieldAtHairline == .a)
    }

    @Test func draggingTopMovesAAndCTogether() {
        let r = SlideRule.dragging(.top, from: start, by: 64 * 2)
        #expect(r.a == 5 && r.b == 4 && r.c == 1)
    }

    @Test func draggingBottomKeepsA() {
        let r = SlideRule.dragging(.bottom, from: start, by: 64 * 2)
        #expect(r.a == 7 && r.b == 2 && r.c == 5)
    }

    @Test func draggingGlassKeepsC() {
        let r = SlideRule.dragging(.hairline, from: start, by: 64 * 2)
        #expect(r.a == 9 && r.b == 6 && r.c == 3)
    }

    @Test func editing() {
        var r = start
        r.set(.a, to: 10)
        #expect(r.a == 10 && r.b == 4 && r.c == 6)
        r.set(.b, to: 12)
        #expect(r.a == 10 && r.b == 12 && r.c == -2)
        r.set(.c, to: 1)
        #expect(r.a == 10 && r.b == 9 && r.c == 1)
    }
}

@Suite struct SwitchingTests {
    let sum = SlideRule(shift: 3, cursor: 4) // 3 + 4 = 7

    @Test func keepingTheScalesRereadsThem() {
        let r = sum.switched(to: .subtraction, keeping: .scales)!
        #expect(r.a == 7 && r.b == 4 && r.c == 3)
        #expect(r.bottomZeroX == sum.bottomZeroX && r.hairlineX == sum.hairlineX)
    }

    @Test func keepingTwoValues() {
        let ab = sum.switched(to: .subtraction, keeping: .values(.a, .b))!
        #expect(ab.a == 3 && ab.b == 4 && ab.c == -1)
        let ac = sum.switched(to: .subtraction, keeping: .values(.a, .c))!
        #expect(ac.a == 3 && ac.b == -4 && ac.c == 7)
        let bc = sum.switched(to: .subtraction, keeping: .values(.b, .c))!
        #expect(bc.a == 11 && bc.b == 4 && bc.c == 7)
    }

    @Test func roundTrip() {
        let there = sum.switched(to: .subtraction, keeping: .values(.a, .b))!
        let back = there.switched(to: .addition, keeping: .values(.a, .b))!
        #expect(back.a == 3 && back.b == 4 && back.c == 7)
    }

    @Test func titles() {
        #expect(Operation.addition.title == "A + B = C")
        #expect(Operation.subtraction.title == "A \u{2212} B = C")
    }
}

@Suite struct ScaleTests {
    @Test func stepChoice() {
        #expect(LinearScale.majorStep(pxPerUnit: 64) == Step(mantissa: 1, exponent: 0))
        #expect(LinearScale.majorStep(pxPerUnit: 40) == Step(mantissa: 2, exponent: 0))
        #expect(LinearScale.majorStep(pxPerUnit: 20) == Step(mantissa: 5, exponent: 0))
        #expect(LinearScale.majorStep(pxPerUnit: 10) == Step(mantissa: 1, exponent: 1))
        #expect(LinearScale.majorStep(pxPerUnit: 1000) == Step(mantissa: 1, exponent: -1))
        #expect(LinearScale.majorStep(pxPerUnit: 0.01) == Step(mantissa: 1, exponent: 4))
    }

    @Test func ticksAroundZero() {
        let ticks = LinearScale.ticks(from: -1, to: 1, pxPerUnit: 64)
        let majors = ticks.filter { $0.kind == .major }
        #expect(majors.map(\.label) == ["\u{2212}1", "0", "1"])
        #expect(ticks.count == 21)
        #expect(ticks.filter { $0.kind == .half }.count == 2)
        #expect(ticks.first { $0.isZero }?.x == 0)
    }

    @Test func decimalLabels() {
        let labels = LinearScale.ticks(from: 0.05, to: 0.35, pxPerUnit: 1000).compactMap(\.label)
        #expect(labels == ["0.1", "0.2", "0.3"])
    }

    @Test func largeLabels() {
        let labels = LinearScale.ticks(from: 0, to: 20_000, pxPerUnit: 0.01).compactMap(\.label)
        #expect(labels == ["0", "10000", "20000"])
    }
}

@Suite struct NumberFormatTests {
    @Test func formatting() {
        #expect(NumberFormat.format(0.1 + 0.2) == "0.3")
        #expect(NumberFormat.format(-2.5) == "\u{2212}2.5")
        #expect(NumberFormat.format(-0.0000001) == "0")
        #expect(NumberFormat.format(42) == "42")
        #expect(NumberFormat.format(1.23456789) == "1.234568")
        #expect(NumberFormat.decimal(units: 5, exponent: -3) == "0.005")
        #expect(NumberFormat.decimal(units: 0, exponent: 2) == "0")
    }

    @Test func parsing() {
        #expect(NumberFormat.parse("12") == 12)
        #expect(NumberFormat.parse("-3.5") == -3.5)
        #expect(NumberFormat.parse("\u{2212}3,5") == -3.5)
        #expect(NumberFormat.parse(" +7 ") == 7)
        #expect(NumberFormat.parse(".5") == 0.5)
        #expect(NumberFormat.parse("") == nil)
        #expect(NumberFormat.parse("-") == nil)
        #expect(NumberFormat.parse("1.2.3") == nil)
        #expect(NumberFormat.parse("1-2") == nil)
        #expect(NumberFormat.parse("abc") == nil)
    }

    @Test func roundTrip() {
        for value in [0, 1, -1, 3.25, -1000.5, 0.001] as [Double] {
            #expect(NumberFormat.parse(NumberFormat.format(value)) == value)
        }
    }
}

@Suite struct AsciiTests {
    @Test func asciiMinus() {
        #expect(NumberFormat.ascii("\u{2212}12.5") == "-12.5")
        #expect(NumberFormat.same("ArrowLeft", "ArrowLeft"))
        #expect(!NumberFormat.same("ArrowLeft", "ArrowRight"))
    }
}

@Suite struct LocaleTests {
    @Test func commaSeparator() {
        let comma = ","
        #expect(NumberFormat.format(-2.5, separator: comma) == "\u{2212}2,5")
        #expect(NumberFormat.decimal(units: 15, exponent: -1, separator: comma) == "1,5")
        #expect(NumberFormat.ascii("\u{2212}2,5", separator: comma) == "-2.5")
        #expect(NumberFormat.parse("2,5", separator: comma) == 2.5)
        #expect(NumberFormat.parse("2.5", separator: comma) == 2.5)
    }

    @Test func otherSeparator() {
        let arabic = "\u{066B}"
        #expect(NumberFormat.format(0.25, separator: arabic) == "0\u{066B}25")
        #expect(NumberFormat.parse("0\u{066B}25", separator: arabic) == 0.25)
        #expect(NumberFormat.ascii("0\u{066B}25", separator: arabic) == "0.25")
    }
}


@Suite struct MultiplicationTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // 2 × 3 = 6
    let start = SlideRule(operation: .multiplication, a: 2, b: 3, c: 6)!

    @Test func readings() {
        #expect(close(start.a, 2) && close(start.b, 3) && close(start.c, 6))
        #expect(start.scale == .logarithmic)
        #expect(start.fieldAtBottomZero == .a)
        // Adding lengths multiplies: the hairline sits at log 2 + log 3 = log 6.
        #expect(close(start.hairlineReading, 0.7781512503836436))
    }

    @Test func draggingSnapsToTicks() {
        // At 420 px per decade, the interval 2…3 has ticks every 0.1.
        let r = SlideRule.dragging(.hairline, from: start, by: 420 * 0.031)
        #expect(close(r.b, 3.2))
        #expect(close(r.c, 6.4))
        let s = SlideRule.dragging(.bottom, from: start, by: 420 * 0.1)
        #expect(close(s.c, 6), "sliding the bottom scale keeps C")
        #expect(close(s.a * s.b, 6))
    }

    @Test func editingRejectsWhatALogScaleCantShow() {
        var r = start
        let zeroA = r.set(.a, to: 0)
        let negativeB = r.set(.b, to: -2)
        #expect(!zeroA && !negativeB)
        #expect(r == start)
        let tenC = r.set(.c, to: 10)
        #expect(tenC)
        #expect(close(r.a, 2) && close(r.b, 5) && close(r.c, 10))
    }

    @Test func switchingFromAddition() {
        let sum = SlideRule(shift: 3, cursor: 4) // 3 + 4 = 7
        #expect(sum.keepOptions(switchingTo: .multiplication) == [.values(.a, .b), .values(.a, .c), .values(.b, .c), .fresh])
        let product = sum.switched(to: .multiplication, keeping: .values(.a, .b))!
        #expect(close(product.c, 12))
        #expect(product.pxPerUnit == SlideRule.defaultZoom(for: .logarithmic))
        let negative = SlideRule(shift: -3, cursor: 4) // −3 + 4 = 1
        #expect(negative.switched(to: .multiplication, keeping: .values(.a, .b)) == nil)
        #expect(close(negative.switched(to: .multiplication, keeping: .values(.b, .c))!.a, 0.25))
    }

    @Test func titles() {
        #expect(Operation.multiplication.title == "A \u{00D7} B = C")
    }
}

@Suite struct LogScaleTests {
    func labels(_ from: Double, _ to: Double, _ px: Double) -> [String] {
        LogScale.ticks(from: from, to: to, pxPerDecade: px).compactMap(\.label)
    }

    @Test func wholeNumbersAtDefaultZoom() {
        let ticks = LogScale.ticks(from: 0, to: 1, pxPerDecade: 420)
        let labelled = ticks.compactMap(\.label)
        for n in ["1", "2", "3", "4", "5", "6", "7", "8", "10"] { // 9 yields to 10, as on many slide rules
            #expect(labelled.contains(n), "label \(n)")
        }
        #expect(ticks.first { $0.isIndex }?.x == 0)
        // Finer near the start of the decade, where there's room.
        #expect(labelled.contains("1.5"))
    }

    @Test func labelsLandOnTicks() {
        for px in [150.0, 300, 420, 900, 2000, 8000] {
            for tick in LogScale.ticks(from: 0, to: 1, pxPerDecade: px) where tick.label != nil {
                #expect(tick.kind == .major)
            }
            // Ticks never crowd closer than the minimum.
            let xs = LogScale.ticks(from: 0, to: 1, pxPerDecade: px).map(\.x).sorted()
            for (left, right) in zip(xs, xs.dropFirst()) {
                #expect(right - left >= LogScale.minTickSpacing - 1e-6, "at \(px) px per decade")
            }
        }
    }

    @Test func otherDecades() {
        let l = labels(1, 3, 420)
        #expect(l.contains("10") && l.contains("20") && l.contains("100") && l.contains("1000"))
        // Wide labels in high decades don't overlap.
        let ticks = LogScale.ticks(from: 3, to: 4, pxPerDecade: 420).filter { $0.label != nil }
        for (left, right) in zip(ticks, ticks.dropFirst()) {
            let gap = right.x - left.x
            #expect(gap >= (LogScale.labelWidth(left.label!) + LogScale.labelWidth(right.label!)) / 2)
        }
        let small = labels(-2, -1, 420)
        #expect(small.contains("0.01") && small.contains("0.02"))
    }

    @Test func zoomedFarOut() {
        let l = labels(-1, 8, 40)
        #expect(l.contains("1") && l.contains("10"))
        #expect(labels(5, 9, 60).contains("10\u{2076}"))
        // No two labels overlap, at any zoom.
        for px in [2.0, 15, 40, 90, 150, 420, 1500, 6000] {
            let ticks = LogScale.ticks(from: -4, to: 7, pxPerDecade: px).filter { $0.label != nil }
            for (left, right) in zip(ticks, ticks.dropFirst()) {
                #expect(right.x - left.x >= (LogScale.labelWidth(left.label!) + LogScale.labelWidth(right.label!)) / 2 - 1e-9, "at \(px)")
            }
        }
        let veryFar = LogScale.ticks(from: -12, to: 12, pxPerDecade: 2)
        #expect(!veryFar.isEmpty && veryFar.count <= 25)
    }

    @Test func snapping() {
        let u = LogScale.snap(0.48, pxPerDecade: 420) // 10^0.48 ≈ 3.02
        #expect((u - 0.47712125471966244).magnitude < 1e-12) // log 3
    }

    @Test func stepping() {
        let next = LogScale.step(from: 0.30102999566398120, direction: 1, labelled: true, pxPerDecade: 420)
        #expect((next - 0.3979400086720376).magnitude < 1e-12) // the next label after 2 is 2.5
    }
}

@Suite struct DivisionTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // 12 ÷ 4 = 3
    let start = SlideRule(operation: .division, a: 12, b: 4, c: 3)!

    @Test func readings() {
        #expect(close(start.a, 12) && close(start.b, 4) && close(start.c, 3))
        #expect(start.scale == .logarithmic)
        #expect(start.fieldAtBottomZero == .c)
        #expect(start.fieldAtHairline == .a)
        #expect(Operation.division.title == "A \u{00F7} B = C")
    }

    @Test func draggingBottomKeepsA() {
        // Sliding the bottom scale moves B under the fixed glass: B and C trade, A stays.
        let r = SlideRule.dragging(.bottom, from: start, by: 420 * 0.1)
        #expect(close(r.a, 12))
        #expect(close(r.b * r.c, 12))
    }

    @Test func draggingGlassKeepsC() {
        let r = SlideRule.dragging(.hairline, from: start, by: 420 * 0.1)
        #expect(close(r.c, 3))
        #expect(close(r.a / r.b, 3))
    }

    @Test func editing() {
        var r = start
        let setA = r.set(.a, to: 20)
        #expect(setA && close(r.b, 4) && close(r.c, 5))
        let setC = r.set(.c, to: 2)
        #expect(setC && close(r.a, 20) && close(r.b, 10))
        let zeroB = r.set(.b, to: 0)
        #expect(!zeroB)
    }

    @Test func switchingFromMultiplication() {
        let product = SlideRule(operation: .multiplication, a: 3, b: 4, c: 12)!
        #expect(product.keepOptions(switchingTo: .division).contains(.scales))
        // The same scales read backwards: 12 ÷ 4 = 3.
        let same = product.switched(to: .division, keeping: .scales)!
        #expect(close(same.a, 12) && close(same.b, 4) && close(same.c, 3))
        #expect(same.hairlineX == product.hairlineX)
        let ab = product.switched(to: .division, keeping: .values(.a, .b))!
        #expect(close(ab.c, 0.75))
        // From addition, leaving the scales doesn't fit a log scale.
        #expect(!SlideRule().keepOptions(switchingTo: .division).contains(.scales))
    }
}

@Suite struct SquareTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // 3² = 9
    let square = SlideRule(operation: .square, a: 3, b: .nan, c: 9)!

    @Test func readings() {
        #expect(close(square.a, 3) && close(square.c, 9))
        #expect(square.shift == 0)
        #expect(square.indexField == nil)
        #expect(square.hairlineTopField == .c && square.hairlineBottomField == .a)
        #expect(Operation.square.title == "A\u{00B2} = C")
        #expect(Operation.squareRoot.title == "\u{221A}A = C")
        #expect(Operation.square.fields == [.a, .c])
    }

    @Test func topScalePacksTwoDecades() {
        let range = square.topScaleRange(width: 800)
        let bottom = square.bottomRange(width: 800)
        #expect(close(range.lower, bottom.0 * 2) && close(range.upper, bottom.1 * 2))
        #expect(range.pxPerUnit == square.pxPerUnit / 2)
    }

    @Test func onlyTheGlassChangesValues() {
        let panned = SlideRule.dragging(.top, from: square, by: 100)
        #expect(close(panned.a, 3) && close(panned.c, 9))
        #expect(panned.origin != square.origin)
        let moved = SlideRule.dragging(.hairline, from: square, by: 420 * 0.125) // ×1.33…
        #expect(close(moved.a, 4))
        #expect(close(moved.c, 16))
    }

    @Test func editing() {
        var r = square
        let setC = r.set(.c, to: 25)
        #expect(setC && close(r.a, 5))
        let zero = r.set(.a, to: 0)
        #expect(!zero && close(r.a, 5))
    }

    @Test func squareRoot() {
        // The same scales, read the other way: √9 = 3.
        let root = square.switched(to: .squareRoot, keeping: .scales)!
        #expect(close(root.a, 9) && close(root.c, 3))
        #expect(root.hairlineX == square.hairlineX)
        #expect(root.hairlineTopField == .a && root.hairlineBottomField == .c)
        // The glass snaps to ticks on the top scale, where A is read.
        let moved = SlideRule.dragging(.hairline, from: root, by: 210 * 0.05)
        #expect(close(moved.a, 10) || close(moved.a, 11) || close(moved.a, 12), "A is \(moved.a)")
        #expect(close(moved.c * moved.c, moved.a))
    }

    @Test func switching() {
        let sum = SlideRule() // 3 + 4 = 7
        #expect(sum.keepOptions(switchingTo: .square) == [.value(.a), .value(.c), .fresh])
        let keepA = sum.switched(to: .square, keeping: .value(.a))!
        #expect(close(keepA.a, 3) && close(keepA.c, 9))
        let keepC = sum.switched(to: .square, keeping: .value(.c))!
        #expect(close(keepC.c, 7) && close(keepC.a * keepC.a, 7))
        // Back to a two-input ruler: there's no B, so A and C are kept.
        #expect(square.keepOptions(switchingTo: .multiplication) == [.values(.a, .c), .fresh])
        let product = square.switched(to: .multiplication, keeping: .values(.a, .c))!
        #expect(close(product.a, 3) && close(product.b, 3) && close(product.c, 9))
        // Negative numbers have no square root on a log scale.
        let negative = SlideRule(shift: -3, cursor: 4) // −3 + 4 = 1
        #expect(negative.switched(to: .squareRoot, keeping: .value(.a)) == nil)
    }
}

@Suite struct CubeTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // 3³ = 27
    let cube = SlideRule(operation: .cube, a: 3, b: .nan, c: 27)!

    @Test func readings() {
        #expect(close(cube.a, 3) && close(cube.c, 27))
        #expect(cube.operation.topScaleFactor == 3)
        #expect(Operation.cube.title == "A\u{00B3} = C")
        #expect(Operation.cubeRoot.title == "\u{221B}A = C")
        #expect(cube.topScaleRange(width: 800).pxPerUnit == cube.pxPerUnit / 3)
    }

    @Test func exactCubeRoots() {
        #expect(Operation.cubeRoot.solve(keeping: .a, 27)!.c == 3)
        #expect(Operation.cubeRoot.solve(keeping: .a, 1000)!.c == 10)
        #expect(Operation.cube.solve(keeping: .c, 8)!.a == 2)
        #expect(Operation.cubeRoot.solve(keeping: .a, -8) == nil)
    }

    @Test func glass() {
        let moved = SlideRule.dragging(.hairline, from: cube, by: 420 * 0.125) // ×1.33…
        #expect(close(moved.a, 4) && close(moved.c, 64))
    }

    @Test func switching() {
        // A³ and ∛A share their scales: 3³ = 27 reads as ∛27 = 3.
        #expect(cube.keepOptions(switchingTo: .cubeRoot).first == .scales)
        let root = cube.switched(to: .cubeRoot, keeping: .scales)!
        #expect(close(root.a, 27) && close(root.c, 3))
        // Squares use a different top scale, so the scales can't stay.
        #expect(!cube.keepOptions(switchingTo: .square).contains(.scales))
        let square = cube.switched(to: .square, keeping: .value(.a))!
        #expect(close(square.c, 9))
    }
}

@Suite struct LogarithmTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // log 100 = 2
    let log = SlideRule(operation: .logarithm, a: 100, b: .nan, c: 2)!

    @Test func readings() {
        #expect(close(log.a, 100) && close(log.c, 2))
        #expect(log.operation.topScale == .linear && log.scale == .logarithmic)
        #expect(log.hairlineTopField == .c && log.hairlineBottomField == .a)
        #expect(Operation.logarithm.title == "log A = C")
    }

    @Test func glassSnapsOnTheLogScale() {
        // From 100, one decade's worth to the right lands on 1000.
        let moved = SlideRule.dragging(.hairline, from: log, by: 420)
        #expect(close(moved.a, 1000) && close(moved.c, 3))
        // Below 1 the logarithm is negative.
        var small = log
        let set = small.set(.a, to: 0.1)
        #expect(set && close(small.c, -1))
    }

    @Test func editingC() {
        var r = log
        let half = r.set(.c, to: 0.5)
        #expect(half && close(r.a, 3.1622776601683795))
        let tooFar = r.set(.c, to: 40)
        #expect(!tooFar)
        let negativeA = r.set(.a, to: -5)
        #expect(!negativeA)
    }

    @Test func switching() {
        // No other ruler shares these scales.
        #expect(!log.keepOptions(switchingTo: .square).contains(.scales))
        #expect(!SlideRule(operation: .multiplication, a: 2, b: 3, c: 6)!.keepOptions(switchingTo: .logarithm).contains(.scales))
        let fromSum = SlideRule().switched(to: .logarithm, keeping: .value(.c))! // 3 + 4 = 7
        #expect(close(fromSum.a, 10_000_000) && close(fromSum.c, 7))
        let toProduct = log.switched(to: .multiplication, keeping: .values(.a, .c))!
        #expect(close(toProduct.b, 0.02))
    }

    @Test func topScaleTicksAreLinear() {
        let range = log.topScaleRange(width: 800)
        let ticks = LinearScale.ticks(from: range.lower, to: range.upper, pxPerUnit: range.pxPerUnit)
        // Labels every 0.2 decades at this zoom: 0, 0.2, 0.4…
        #expect(ticks.contains { $0.label == "1" })
        #expect(ticks.contains { $0.label == NumberFormat.format(0.2) })
    }
}

@Suite struct ExponentialTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // 10² = 100
    let exp = SlideRule(operation: .exponential, a: 2, b: .nan, c: 100)!

    @Test func readings() {
        #expect(close(exp.a, 2) && close(exp.c, 100))
        #expect(exp.hairlineTopField == .a && exp.hairlineBottomField == .c)
        #expect(Operation.exponential.title == "10\u{1D2C} = C")
        #expect(Operation.exponential.written(a: "2", b: "", c: "100") == "10^2 = 100")
    }

    @Test func glassSnapsOnTheLinearTopScale() {
        // At 420 px per decade the top scale has ticks every 0.05.
        let moved = SlideRule.dragging(.hairline, from: exp, by: 420 * 0.31)
        #expect(close(moved.a, 2.3))
        #expect(close(moved.c, 199.52623149688787))
        var stepped = exp
        stepped.nudge(.hairline, direction: -1, large: true)
        #expect(close(stepped.a, 1.8))
    }

    @Test func editing() {
        var r = exp
        let negative = r.set(.a, to: -1)
        #expect(negative && close(r.c, 0.1))
        let zeroC = r.set(.c, to: 0)
        #expect(!zeroC)
        let tooFar = r.set(.a, to: 40)
        #expect(!tooFar)
    }

    @Test func sharesScalesWithLogarithm() {
        #expect(exp.keepOptions(switchingTo: .logarithm).first == .scales)
        let log = exp.switched(to: .logarithm, keeping: .scales)!
        #expect(close(log.a, 100) && close(log.c, 2))
        #expect(log.hairlineX == exp.hairlineX)
    }
}

@Suite struct ReciprocalTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    // 1 / 4 = 0.25
    let rec = SlideRule(operation: .reciprocal, a: 4, b: .nan, c: 0.25)!

    @Test func readings() {
        #expect(close(rec.a, 4) && close(rec.c, 0.25))
        #expect(rec.hairlineTopField == .c && rec.hairlineBottomField == .a)
        #expect(Operation.reciprocal.title == "1 / A = C")
        #expect(Operation.reciprocal.isUnary)
    }

    @Test func topScaleRunsBackwards() {
        let range = rec.topScaleRange(width: 600)
        #expect(range.mirrored && range.lower < range.upper && range.pxPerUnit == rec.pxPerUnit)
        // The view's left edge on the bottom scale is the right end of the top scale's readings.
        #expect(close(range.upper, -rec.topRange(width: 600).0))
    }

    @Test func glassSnapsOnTheBottomScale() {
        let moved = SlideRule.dragging(.hairline, from: rec, by: 420 * (log10(5) - log10(4)) + 2)
        #expect(close(moved.a, 5) && close(moved.c, 0.2))
    }

    @Test func editing() {
        var r = rec
        let fromC = r.set(.c, to: 8)
        #expect(fromC && close(r.a, 0.125))
        let zero = r.set(.a, to: 0)
        #expect(!zero)
        let negative = r.set(.c, to: -2)
        #expect(!negative)
    }

    @Test func switching() {
        #expect(!rec.keepOptions(switchingTo: .reciprocal).isEmpty)
        #expect(!rec.keepOptions(switchingTo: .multiplication).contains(.scales))
        #expect(!SlideRule(operation: .square, a: 2, b: .nan, c: 4)!.keepOptions(switchingTo: .reciprocal).contains(.scales))
        let square = rec.switched(to: .square, keeping: .value(.a))!
        #expect(close(square.c, 16))
    }
}

@Suite struct TrigTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func exactTextbookValues() {
        #expect(Trig.sin(degrees: 30) == 0.5)
        #expect(Trig.sin(degrees: 180) == 0)
        #expect(Trig.sin(degrees: -90) == -1)
        #expect(Trig.cos(degrees: 60) == 0.5)
        #expect(Trig.cos(degrees: 90) == 0)
        #expect(Trig.tan(degrees: 45) == 1)
        #expect(Trig.tan(degrees: -135) == 1)
        #expect(Trig.tan(degrees: 90).isNaN && Trig.tan(degrees: 270).isNaN)
        #expect(Trig.asin(degrees: 0.5) == 30)
        #expect(Trig.atan(degrees: 1) == 45)
        #expect(Trig.atan(degrees: -1e12) < -89.99)
        #expect(close(Trig.atan(degrees: 0.3), 16.69924423399362))
    }

    @Test func readings() {
        let sine = SlideRule(operation: .sine, a: 30, b: .nan, c: 0.5)!
        #expect(sine.a == 30 && sine.c == 0.5)
        #expect(sine.hairlineTopField == .a && sine.hairlineBottomField == .c)
        #expect(Operation.sine.title == "sin A = C")
        #expect(Operation.cosine.written(a: "60", b: "", c: "0.5") == "cos 60\u{00B0} = 0.5")
        #expect(sine.pxPerUnit == 4)
    }

    @Test func glassSnapsToDegrees() {
        let sine = SlideRule(operation: .sine, a: 30, b: .nan, c: 0.5)!
        // At 4 px per degree the angle scale has labels every 15° and ticks every 5°.
        let moved = SlideRule.dragging(.hairline, from: sine, by: 4 * 59)
        #expect(moved.a == 90 && moved.c == 1)
        var stepped = sine
        stepped.nudge(.hairline, direction: 1, large: true)
        #expect(stepped.a == 45)
    }

    @Test func typedValuesPickTheNearestAngle() {
        var r = SlideRule(operation: .sine, a: 170, b: .nan, c: Trig.sin(degrees: 170))!
        let half = r.set(.c, to: 0.5)
        #expect(half && r.a == 150)
        let tooBig = r.set(.c, to: 2)
        #expect(!tooBig)
        var cosine = SlideRule(operation: .cosine, a: -50, b: .nan, c: 0)!
        let cosHalf = cosine.set(.c, to: 0.5)
        #expect(cosHalf && cosine.a == -60)
        var tangent = SlideRule(operation: .tangent, a: 400, b: .nan, c: 0)!
        let one = tangent.set(.c, to: 1)
        #expect(one && tangent.a == 405)
        let ninety = tangent.set(.a, to: 90)
        #expect(ninety && tangent.c.isNaN)
    }

    @Test func angleTicks() {
        let ticks = AngleScale.ticks(from: -10, to: 100, pxPerDegree: 4)
        let labels = ticks.compactMap(\.label)
        #expect(labels.contains("90\u{00B0}") && labels.contains("45\u{00B0}") && labels.contains("0\u{00B0}"))
        // Zoomed right in, it falls back to decimal steps.
        let fine = AngleScale.ticks(from: 0, to: 2, pxPerDegree: 400)
        #expect(fine.compactMap(\.label).contains("1\u{00B0}"))
    }

    @Test func sineTicksSitUnderTheirAngles() {
        let px = 4.0
        let ticks = TrigScale.ticks(.sine, from: -200, to: 400, pxPerDegree: px)
        func at(_ degrees: Double) -> Tick? { ticks.first { ($0.x / px - degrees).magnitude < 1e-6 } }
        #expect(at(0)?.label == "0" && at(0)?.isIndex == true)
        #expect(at(90)?.label == "1" && at(270)?.label == NumberFormat.format(-1))
        #expect(at(30) != nil && at(150) != nil)  // 0.5, twice
        #expect(at(390) != nil)                    // and again a turn later
        // Never closer together than the minimum spacing.
        let xs = ticks.map(\.x)
        #expect(zip(xs, xs.dropFirst()).allSatisfy { $1 - $0 >= TrigScale.minTickSpacing - 1e-9 })
        #expect(Set(ticks.map(\.index)).count == ticks.count)
    }

    @Test func cosineAndTangentTicks() {
        let px = 4.0
        let cos = TrigScale.ticks(.cosine, from: -100, to: 200, pxPerDegree: px)
        #expect(cos.contains { ($0.x / px).magnitude < 1e-6 && $0.label == "1" })
        #expect(cos.contains { ($0.x / px - 90).magnitude < 1e-6 && $0.isIndex })
        let tan = TrigScale.ticks(.tangent, from: -100, to: 200, pxPerDegree: px)
        #expect(tan.contains { ($0.x / px - 45).magnitude < 1e-6 && $0.label == "1" })
        #expect(tan.contains { ($0.x / px - 180).magnitude < 1e-6 && $0.isIndex })
        // Zoomed in, the big numbers get room next to the asymptote.
        #expect(TrigScale.ticks(.tangent, from: 60, to: 100, pxPerDegree: 20).contains { $0.label == "10" })
        #expect(Set(tan.map(\.index)).count == tan.count)
    }

    @Test func switching() {
        let sine = SlideRule(operation: .sine, a: 30, b: .nan, c: 0.5)!
        #expect(!sine.keepOptions(switchingTo: .cosine).contains(.scales))
        let cos = sine.switched(to: .cosine, keeping: .value(.a))!
        #expect(cos.c == Trig.cos(degrees: 30))
        let add = SlideRule()
        let fromAdd = add.switched(to: .tangent, keeping: .value(.a))!
        #expect(fromAdd.a == 3 && fromAdd.pxPerUnit == 4)
        #expect(add.switched(to: .sine, keeping: .value(.c)) == nil) // C is 7
    }
}

@Suite struct TangentAsymptoteTests {
    @Test func marked() {
        let px = 4.0
        let tan = TrigScale.ticks(.tangent, from: -100, to: 300, pxPerDegree: px)
        let marks = tan.filter { $0.label == "\u{00B1}\u{221E}" }.map { $0.x / px }
        #expect(marks == [-90, 90, 270])
        #expect(Set(tan.map(\.index)).count == tan.count)
    }
}

@Suite struct InverseTrigTests {
    @Test func readings() {
        let r = SlideRule(operation: .arcsine, a: 0.5, b: .nan, c: 30)!
        #expect(r.a == 0.5 && r.c == 30)
        #expect(r.hairlineTopField == .c && r.hairlineBottomField == .a)
        #expect(Operation.arcsine.title == "arcsin A = C")
        #expect(Operation.arccosine.written(a: "0.5", b: "", c: "60") == "arccos 0.5 = 60\u{00B0}")
        #expect(Operation.arccosine.angleField == .c && Operation.sine.angleField == .a)
    }

    @Test func typingAGoesToTheNearestAngle() {
        // From scratch, the calculator's answer.
        var r = SlideRule(operation: .arccosine, a: -0.5, b: .nan, c: 120)!
        #expect(r.c == 120)
        let tooBig = r.set(.a, to: 1.5)
        #expect(!tooBig)
        // Any angle is fine for C, and A follows.
        let beyond = r.set(.c, to: 200)
        #expect(beyond && r.a == Trig.cos(degrees: 200))
        // From 200°, the nearest angle with cosine 0.5 is 300°, not 60°.
        let half = r.set(.a, to: 0.5)
        #expect(half && r.c == 300)

        var t = SlideRule(operation: .arctangent, a: 0, b: .nan, c: 0)!
        let one = t.set(.a, to: -1)
        #expect(one && t.c == -45)
        let ninety = t.set(.c, to: 90)
        #expect(ninety && t.a == .infinity)
        let minusInfinity = t.set(.a, to: NumberFormat.parse("\u{2212}\u{221E}")!)
        #expect(minusInfinity && t.c == -90)
        #expect(NumberFormat.format(t.a) == "\u{2212}\u{221E}")
        let hundred = t.set(.c, to: 100)
        #expect(hundred && t.a < -5.6 && t.a > -5.7)
        #expect(t.set(.c, to: 270) && t.a == -.infinity)
    }

    @Test func glassSlidesAnywhere() {
        let r = SlideRule(operation: .arcsine, a: 0, b: .nan, c: 0)!
        // 30° is sin 0.5: a drag that ends near it lands on it.
        let moved = SlideRule.dragging(.hairline, from: r, by: 4 * 31)
        #expect(moved.a == 0.5 && moved.c == 30)
        let far = SlideRule.dragging(.hairline, from: r, by: 4 * 151)
        #expect(far.c == 150 && far.a == 0.5)
        var stepped = r
        stepped.nudge(.hairline, direction: 1, large: false)
        #expect(stepped.c > 0 && stepped.c < 10)
        // Over the asymptote and on to 100°.
        let t = SlideRule(operation: .arctangent, a: 1, b: .nan, c: 45)!
        let onto = SlideRule.dragging(.hairline, from: t, by: 4 * 45)
        #expect(onto.c == 90 && onto.a == .infinity)
        let past = SlideRule.dragging(.hairline, from: t, by: 4 * 55)
        #expect(past.c > 90 && past.c < 110 && past.a < 0)
    }

    @Test func switchingWithTheForwardRuler() {
        let sine = SlideRule(operation: .sine, a: 30, b: .nan, c: 0.5)!
        #expect(sine.keepOptions(switchingTo: .arcsine).first == .scales)
        let back = sine.switched(to: .arcsine, keeping: .scales)!
        #expect(back.a == 0.5 && back.c == 30)
        let beyond = SlideRule(operation: .sine, a: 150, b: .nan, c: 0.5)!
        #expect(beyond.switched(to: .arcsine, keeping: .scales)!.c == 150)
        #expect(beyond.switched(to: .arcsine, keeping: .value(.c))!.c == 0.5) // the number itself, now an angle
    }
}

@Suite struct NaturalLogTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func lnAndE() {
        var ln = SlideRule(operation: .naturalLogarithm, a: 10, b: .nan, c: 2.302585092994046)!
        #expect(close(ln.c, 2.302585092994046))
        #expect(Operation.naturalLogarithm.title == "ln A = C")
        let one = ln.set(.c, to: 1)
        #expect(one && close(ln.a, 2.718281828459045))
        let exp = ln.switched(to: .naturalExponential, keeping: .scales)!
        #expect(close(exp.a, 1) && close(exp.c, 2.718281828459045))
        #expect(Operation.naturalExponential.title == "e\u{1D2C} = C")
        #expect(!ln.keepOptions(switchingTo: .logarithm).contains(.scales))
    }
}

@Suite struct PowerTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func readingsAndEditing() {
        var p = SlideRule(operation: .power, a: 2, b: 10, c: 1024)!
        #expect(close(p.a, 2) && close(p.b, 10) && close(p.c, 1024))
        #expect(p.indexField == .a && p.hairlineTopField == .c && p.hairlineBottomField == .b)
        #expect(Operation.power.title == "A\u{1D2E} = C")
        let eight = p.set(.c, to: 8)
        #expect(eight && close(p.b, 3))
        let one = p.set(.a, to: 1)
        #expect(!one)
    }

    @Test func slidingTheBottomScaleKeepsC() {
        let p = SlideRule(operation: .power, a: 2, b: 6, c: 64)!
        let moved = SlideRule.dragging(.bottom, from: p, by: 37)
        #expect(close(moved.c, 64))
        #expect(moved.a != p.a)
    }

    @Test func logBaseSharesTheScales() {
        let p = SlideRule(operation: .power, a: 2, b: 6, c: 64)!
        #expect(p.keepOptions(switchingTo: .logBase).first == .scales)
        let log = p.switched(to: .logBase, keeping: .scales)!
        #expect(close(log.a, 64) && close(log.b, 2) && close(log.c, 6))
        #expect(log.indexField == .b && log.hairlineTopField == .a && log.hairlineBottomField == .c)
        var edited = log
        let base8 = edited.set(.b, to: 8)
        #expect(base8 && close(edited.c, 2))
        #expect(Operation.logBase.written(a: "64", b: "2", c: "6") == "log_2 64 = 6")
    }

    @Test func logLogTicks() {
        let ticks = LogLogScale.ticks(from: -1, to: 1, pxPerDecade: 420)
        let labels = Set(ticks.compactMap(\.label))
        #expect(labels.contains("2") && labels.contains("10") && labels.contains("100"))
        #expect(ticks.contains { $0.label == "10" && $0.isIndex && $0.x == 0 })
        #expect(Set(ticks.map(\.index)).count == ticks.count)
        let xs = ticks.map(\.x)
        #expect(zip(xs, xs.dropFirst()).allSatisfy { $1 - $0 >= 7 - 1e-9 })
        // Far out: powers of ten.
        #expect(LogLogScale.ticks(from: 1.5, to: 2.4, pxPerDecade: 420).contains { $0.label == "10\u{00B9}\u{2070}\u{2070}" })
    }
}

@Suite struct HyperbolicTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func values() {
        #expect(close(Hyperbolic.sinh(1), 1.1752011936438014))
        #expect(Hyperbolic.cosh(0) == 1 && Hyperbolic.sinh(0) == 0 && Hyperbolic.tanh(0) == 0)
        #expect(close(Hyperbolic.asinh(Hyperbolic.sinh(2.5)), 2.5))
        #expect(close(Hyperbolic.atanh(0.5), 0.5493061443340549))
    }

    @Test func rulers() {
        var cosh = SlideRule(operation: .hyperbolicCosine, a: -1, b: .nan, c: Hyperbolic.cosh(-1))!
        #expect(cosh.a == -1 && cosh.hairlineTopField == .a)
        let two = cosh.set(.c, to: 2)
        #expect(two && cosh.a < 0 && close(cosh.c, 2))
        let low = cosh.set(.c, to: 0.5)
        #expect(!low)
        var tanh = SlideRule(operation: .hyperbolicTangent, a: 0, b: .nan, c: 0)!
        let one = tanh.set(.c, to: 1)
        #expect(!one)
        let far = SlideRule.dragging(.hairline, from: tanh, by: 64 * 100)
        #expect(far.a == HyperbolicScale.inputLimit)
    }

    @Test func ticks() {
        for function in [HyperbolicFunction.sine, .cosine, .tangent] {
            let ticks = HyperbolicScale.ticks(function, from: -4, to: 4, pxPerUnit: 64)
            #expect(!ticks.isEmpty)
            #expect(Set(ticks.map(\.index)).count == ticks.count)
            let xs = ticks.map(\.x)
            #expect(zip(xs, xs.dropFirst()).allSatisfy { $1 - $0 >= 7 - 1e-9 })
        }
        let cosh = HyperbolicScale.ticks(.cosine, from: -4, to: 4, pxPerUnit: 64)
        #expect(cosh.contains { $0.x == 0 && $0.label == "1" })
        #expect(HyperbolicScale.ticks(.tangent, from: -4, to: 4, pxPerUnit: 64).contains { $0.label == NumberFormat.format(0.5) })
    }
}

@Suite struct PlainFactorTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func negation() {
        var n = SlideRule(operation: .negation, a: 3, b: .nan, c: -3)!
        #expect(n.a == 3 && n.c == -3 && n.topScaleRange(width: 600).mirrored)
        let back = n.set(.c, to: 5)
        #expect(back && n.a == -5)
        #expect(Operation.negation.written(a: "\u{2212}5", b: "", c: "5") == "\u{2212}(\u{2212}5) = 5")
        #expect(Operation.negation.title == "\u{2212}A = C")
    }

    @Test func degreesToRadians() {
        var d = SlideRule(operation: .degreesToRadians, a: 180, b: .nan, c: Double.pi)!
        #expect(close(d.c, Double.pi) && d.pxPerUnit == 4)
        #expect(Operation.degreesToRadians.title == "A\u{00B0} = C rad")
        let one = d.set(.c, to: 1)
        #expect(one && close(d.a, 57.29577951308232))
        // The glass steps through angles.
        let moved = SlideRule.dragging(.hairline, from: SlideRule(operation: .degreesToRadians, a: 0, b: .nan, c: 0)!, by: 4 * 44)
        #expect(moved.a == 45)
    }

    @Test func piTimes() {
        let p = SlideRule(operation: .piTimes, a: 2, b: .nan, c: 2 * Double.pi)!
        #expect(close(p.c, 2 * Double.pi))
        #expect(Operation.piTimes.title == "\u{03C0} \u{00D7} A = C")
    }
}

@Suite struct BigNumberTests {
    @Test func scientific() {
        #expect(NumberFormat.format(4.623_243_6e48, separator: ",") == "4,62324 \u{00D7} 10\u{2074}\u{2078}")
        #expect(NumberFormat.format(-1e20, separator: ",") == "\u{2212}1 \u{00D7} 10\u{00B2}\u{2070}")
        #expect(NumberFormat.format(123_456_789, separator: ",") == "123456789")
    }
}

@Suite struct StartFreshTests {
    @Test func everyRulerCanStartFresh() {
        let odd = SlideRule(operation: .arctangent, a: -3.4, b: .nan, c: 106.38954)!
        for target in Operation.allCases where target != odd.operation {
            #expect(odd.keepOptions(switchingTo: target).last == .fresh)
            let fresh = odd.switched(to: target, keeping: .fresh)
            #expect(fresh != nil, "\(target)")
            if let fresh { #expect(fresh.value(.c).isFinite, "\(target)") }
        }
        let log = odd.switched(to: .logarithm, keeping: .fresh)!
        #expect(log.a == 100 && log.c == 2)
    }
}

@Suite struct RootTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func cubeRootOfEight() {
        var r = SlideRule(operation: .root, a: 8, b: 3, c: 2)!
        #expect(close(r.a, 8) && close(r.b, 3) && close(r.c, 2))
        #expect(r.indexField == .c && r.hairlineTopField == .a && r.hairlineBottomField == .b)
        #expect(Operation.root.title == "\u{1D2E}\u{221A}A = C")
        #expect(Operation.root.written(a: "8", b: "3", c: "2") == "8^(1/3) = 2")
        let square = r.set(.b, to: 2)
        #expect(square && close(r.c, 8.0.squareRoot()))
        let fromPower = SlideRule(operation: .power, a: 2, b: 6, c: 64)!.switched(to: .root, keeping: .scales)!
        #expect(close(fromPower.a, 64) && close(fromPower.b, 6) && close(fromPower.c, 2))
    }
}

@Suite struct BelowOneTests {
    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 * max(1, y.magnitude) }

    @Test func powersBelowOne() {
        var p = SlideRule(operation: .power, a: 0.5, b: 3, c: 0.125)!
        #expect(p.belowOne && close(p.a, 0.5) && close(p.c, 0.125))
        // 0.5 sits where 2 does.
        #expect(close(p.shift, LogLogScale.position(2)))
        let backUp = p.set(.a, to: 2)
        #expect(backUp && !p.belowOne && close(p.c, 8))
        // A and C on different sides of 1: no power does that.
        let across = p.set(.c, to: 0.5)
        #expect(!across)
    }

    @Test func flippingTurnsValuesIntoReciprocals() {
        var p = SlideRule(operation: .power, a: 2, b: 3, c: 8)!
        p.flipBranch()
        #expect(p.belowOne && close(p.a, 0.5) && close(p.b, 3) && close(p.c, 0.125))
        var log = p.switched(to: .logBase, keeping: .scales)!
        #expect(close(log.a, 0.125) && close(log.b, 0.5) && close(log.c, 3))
        let tenth = log.set(.b, to: 0.1)
        #expect(tenth && close(log.c, 0.903089986991944))
        var root = SlideRule(operation: .root, a: 0.001, b: 3, c: 0.1)!
        #expect(root.belowOne && close(root.c, 0.1))
        root.flipBranch()
        #expect(close(root.a, 1000) && close(root.c, 10))
    }

    @Test func ll0Ticks() {
        let ticks = LogLogScale.ticks(from: -1, to: 1, pxPerDecade: 420, belowOne: true)
        let labels = Set(ticks.compactMap(\.label))
        #expect(labels.contains(NumberFormat.format(0.5)) && labels.contains(NumberFormat.format(0.1)) && labels.contains(NumberFormat.format(0.7)))
        #expect(ticks.contains { $0.isIndex && $0.x.magnitude < 1e-9 })
        #expect(ticks.contains { $0.label == "10\u{207B}\u{2074}" })
        #expect(Set(ticks.map(\.index)).count == ticks.count)
        let xs = ticks.map(\.x)
        #expect(zip(xs, xs.dropFirst()).allSatisfy { $1 - $0 >= 7 - 1e-9 })
        #expect(LogLogScale.ticks(from: 1.5, to: 2.4, pxPerDecade: 420, belowOne: true).contains { $0.label == "10\u{207B}\u{00B9}\u{2070}\u{2070}" })
        // Snapping lands on 0.5.
        #expect(close(LogLogScale.snap(LogLogScale.position(0.5) + 0.003, pxPerDecade: 420, belowOne: true), LogLogScale.position(0.5)))
    }
}
