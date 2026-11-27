import XCTest
@testable import MacMoxCore

final class PointerMathTests: XCTestCase {
    func testSubpixelAccumulationZeroDrift() {
        var scaler = PointerDeltaScaler()

        let first = scaler.scale(dx: 1.0, dy: 1.0, multiplier: 0.5)
        XCTAssertEqual(first.dx, 0.0)
        XCTAssertEqual(first.dy, 0.0)

        let second = scaler.scale(dx: 1.0, dy: 1.0, multiplier: 0.5)
        XCTAssertEqual(second.dx, 1.0)
        XCTAssertEqual(second.dy, 1.0)
    }

    func testUpscalingPreservesTotal() {
        var scaler = PointerDeltaScaler()
        var totalX = 0.0
        var totalY = 0.0

        for _ in 0..<10 {
            let out = scaler.scale(dx: 1.0, dy: -2.0, multiplier: 1.5)
            totalX += out.dx
            totalY += out.dy
        }

        XCTAssertEqual(totalX, 15.0, accuracy: 0.001)
        XCTAssertEqual(totalY, -30.0, accuracy: 0.001)
    }
}
