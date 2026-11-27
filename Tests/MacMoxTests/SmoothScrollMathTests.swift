import XCTest
@testable import MacMoxCore

final class SmoothScrollMathTests: XCTestCase {
    func testCurveEndpointsAndMonotonicity() {
        for curve in ScrollCurve.allCases {
            XCTAssertEqual(curve.evaluate(0.0), 0.0, accuracy: 0.0001)
            XCTAssertEqual(curve.evaluate(1.0), 1.0, accuracy: 0.0001)
            XCTAssertEqual(curve.evaluate(-0.5), 0.0, accuracy: 0.0001)
            XCTAssertEqual(curve.evaluate(1.5), 1.0, accuracy: 0.0001)

            var prev = 0.0
            for i in 1...20 {
                let t = Double(i) / 20.0
                let v = curve.evaluate(t)
                XCTAssertGreaterThanOrEqual(v, prev)
                prev = v
            }
        }
    }

    func testSingleTickConvergesToStepPixels() {
        var accumulator = SmoothScrollAccumulator()
        var config = ScrollConfig()
        config.stepPixels = 60.0
        config.durationSeconds = 0.24
        config.curve = .easeOutCubic

        accumulator.addTick(deltaX: 0, deltaY: -1, now: 1.0, config: config)
        XCTAssertTrue(accumulator.isActive)

        var totalY: Int32 = 0
        var totalX: Int32 = 0
        var steps = 0
        while accumulator.isActive && steps < 100 {
            let res = accumulator.step(dt: 0.008)
            totalX += res.pixelX
            totalY += res.pixelY
            steps += 1
        }

        XCTAssertFalse(accumulator.isActive)
        XCTAssertEqual(totalX, 0)
        XCTAssertTrue(abs(totalY - (-60)) <= 1, "Expected totalY near -60, got \(totalY)")
    }

    func testRapidTicksAccelerateAndDirectionReversalResets() {
        var accumulator = SmoothScrollAccumulator()
        var config = ScrollConfig()
        config.stepPixels = 40.0
        config.durationSeconds = 0.20
        config.accelerationFactor = 2.0

        accumulator.addTick(deltaX: 0, deltaY: 1, now: 1.00, config: config)
        accumulator.addTick(deltaX: 0, deltaY: 1, now: 1.05, config: config)

        var boostedSum: Int32 = 0
        while accumulator.isActive {
            boostedSum += accumulator.step(dt: 0.01).pixelY
        }
        XCTAssertGreaterThan(boostedSum, 80)

        // Reverse direction immediately
        accumulator.addTick(deltaX: 0, deltaY: 1, now: 2.00, config: config)
        accumulator.addTick(deltaX: 0, deltaY: -1, now: 2.02, config: config)
        var reversedSum: Int32 = 0
        while accumulator.isActive {
            reversedSum += accumulator.step(dt: 0.01).pixelY
        }
        XCTAssertTrue(abs(reversedSum - (-40)) <= 1, "Expected reset to single negative step (-40), got \(reversedSum)")
    }

    func testResetClearsActiveImpulses() {
        var accumulator = SmoothScrollAccumulator()
        accumulator.addTick(deltaX: 2, deltaY: 3, now: 0.0, config: ScrollConfig())
        XCTAssertTrue(accumulator.isActive)
        accumulator.reset()
        XCTAssertFalse(accumulator.isActive)
        let out = accumulator.step(dt: 0.016)
        XCTAssertEqual(out.pixelX, 0)
        XCTAssertEqual(out.pixelY, 0)
        XCTAssertFalse(out.isActive)
    }
}
