import Testing
@testable import RulerKit

@Suite struct AdditionRulerTests {
    let start = AdditionRuler(a: 3, b: 4, origin: -1, pxPerUnit: 64)

    func close(_ x: Double, _ y: Double) -> Bool { (x - y).magnitude < 1e-9 }

    @Test func geometry() {
        #expect(start.c == 7)
        #expect(start.bottomZeroX == start.topX(3))
        // The hairline reads B on the bottom scale and C on the top scale.
        #expect(start.bottomX(start.b) == start.hairlineX)
        #expect(start.topX(start.c) == start.hairlineX)
    }

    @Test func draggingTopChangesAKeepsB() {
        let r = AdditionRuler.dragging(.top, from: start, by: 64 * 2)
        #expect(r.a == 1)
        #expect(r.b == 4)
        #expect(r.c == 5)
        // The top scale moved right by exactly two units; the bottom scale stayed.
        #expect(close(r.topZeroX, start.topZeroX + 128))
        #expect(close(r.bottomZeroX, start.bottomZeroX))
        #expect(close(r.hairlineX, start.hairlineX))
    }

    @Test func draggingBottomKeepsC() {
        let r = AdditionRuler.dragging(.bottom, from: start, by: 64 * 2)
        #expect(r.a == 5)
        #expect(r.b == 2)
        #expect(r.c == 7)
        #expect(close(r.topZeroX, start.topZeroX))
        #expect(close(r.bottomZeroX, start.bottomZeroX + 128))
        #expect(close(r.hairlineX, start.hairlineX))
    }

    @Test func draggingHairlineChangesBAndC() {
        let r = AdditionRuler.dragging(.hairline, from: start, by: -64 * 5)
        #expect(r.a == 3)
        #expect(r.b == -1)
        #expect(r.c == 2)
    }

    @Test func draggingAllOnlyPans() {
        let r = AdditionRuler.dragging(.all, from: start, by: 100)
        #expect(r.a == 3 && r.b == 4)
        #expect(close(r.origin, start.origin - 100.0 / 64))
        #expect(close(r.hairlineX, start.hairlineX + 100))
    }

    @Test func draggingSnapsToTheSmallestVisibleTick() {
        // At 64 px per unit the labels are whole numbers with tenths in between.
        #expect(start.snapStep == Step(mantissa: 1, exponent: -1))
        #expect(start.fractionDigits == 1)
        let r = AdditionRuler.dragging(.hairline, from: start, by: 64 * 1.43)
        #expect(r.b == 5.4)
        #expect(NumberFormat.format(r.c) == "8.4")
        let s = AdditionRuler.dragging(.bottom, from: start, by: 64 * 0.26)
        #expect(s.a == 3.3)
        #expect(close(s.b, 3.7))
        #expect(close(s.c, 7))
    }

    @Test func snapStepFollowsTheTicks() {
        var r = start
        r.pxPerUnit = 640 // labels every 0.1, ticks every 0.01
        #expect(r.snapStep == Step(mantissa: 1, exponent: -2))
        #expect(AdditionRuler.dragging(.hairline, from: r, by: 640 * 0.333).b == 4.33)
        r.pxPerUnit = 40 // labels every 2, ticks every 0.5
        #expect(r.snapStep == Step(mantissa: 5, exponent: -1))
        #expect(AdditionRuler.dragging(.hairline, from: r, by: 40 * 0.8).b == 5)
        r.pxPerUnit = 20 // labels every 5, ticks every 1
        #expect(r.snapStep == Step(mantissa: 1, exponent: 0))
        #expect(AdditionRuler.dragging(.hairline, from: r, by: 20 * 2.4).b == 6)
    }

    @Test func snapIsExactForDecimals() {
        let tenth = Step(mantissa: 1, exponent: -1)
        #expect(tenth.snap(5.43) == 5.4)
        #expect(tenth.snap(0.1 + 0.2) == 0.3)
        #expect(Step(mantissa: 5, exponent: -1).snap(2.7) == 2.5)
    }

    @Test func editing() {
        var r = start
        r.setA(10)
        #expect(r.b == 4 && r.c == 14)
        r.setB(-2)
        #expect(r.c == 8)
        r.setC(1)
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
        r.setB(500)
        r.reveal(width: 800)
        for value in [0, r.a, r.c] {
            let x = r.topX(value)
            #expect(x >= 71 && x <= 729)
        }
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
