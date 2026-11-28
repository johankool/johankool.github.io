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
        #expect(sum.keepOptions(switchingTo: .multiplication) == [.values(.a, .b), .values(.a, .c), .values(.b, .c)])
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
        #expect(sum.keepOptions(switchingTo: .square) == [.value(.a), .value(.c)])
        let keepA = sum.switched(to: .square, keeping: .value(.a))!
        #expect(close(keepA.a, 3) && close(keepA.c, 9))
        let keepC = sum.switched(to: .square, keeping: .value(.c))!
        #expect(close(keepC.c, 7) && close(keepC.a * keepC.a, 7))
        // Back to a two-input ruler: there's no B, so A and C are kept.
        #expect(square.keepOptions(switchingTo: .multiplication) == [.values(.a, .c)])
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
