import Foundation

public struct ScrollImpulse: Sendable {
    public var totalX: Double
    public var totalY: Double
    public var elapsed: Double
    public var duration: Double
    public var previousProgress: Double
    public var curve: ScrollCurve

    public init(
        totalX: Double,
        totalY: Double,
        duration: Double,
        curve: ScrollCurve
    ) {
        self.totalX = totalX
        self.totalY = totalY
        self.elapsed = 0.0
        self.duration = max(duration, 0.01)
        self.previousProgress = 0.0
        self.curve = curve
    }
}

public struct SmoothScrollAccumulator: Sendable {
    private var impulses: [ScrollImpulse] = []
    private var lastTickTime: Double = -10.0
    private var lastSignY: Double = 0.0
    private var lastSignX: Double = 0.0
    private var consecutiveBoost: Double = 1.0
    private var remainderX: Double = 0.0
    private var remainderY: Double = 0.0

    public init() {}

    public var isActive: Bool {
        !impulses.isEmpty
    }

    public mutating func addTick(
        deltaX: Double,
        deltaY: Double,
        now: Double,
        config: ScrollConfig
    ) {
        let signY = deltaY == 0 ? 0 : (deltaY > 0 ? 1.0 : -1.0)
        let signX = deltaX == 0 ? 0 : (deltaX > 0 ? 1.0 : -1.0)
        let dt = now - lastTickTime

        let reversedY = (signY != 0 && lastSignY != 0 && signY != lastSignY)
        let reversedX = (signX != 0 && lastSignX != 0 && signX != lastSignX)

        if reversedY || reversedX {
            impulses.removeAll(keepingCapacity: true)
            remainderX = 0.0
            remainderY = 0.0
            consecutiveBoost = 1.0
        } else if dt < 0.14 && dt >= 0 {
            let maxBoost = max(1.0, config.accelerationFactor * 2.5)
            consecutiveBoost = min(maxBoost, consecutiveBoost * (1.0 + (config.accelerationFactor - 1.0) * 0.45))
        } else if dt > 0.25 {
            consecutiveBoost = 1.0
        }

        if signY != 0 { lastSignY = signY }
        if signX != 0 { lastSignX = signX }
        lastTickTime = now

        let step = config.stepPixels * consecutiveBoost
        let impulse = ScrollImpulse(
            totalX: deltaX * step,
            totalY: deltaY * step,
            duration: config.durationSeconds,
            curve: config.curve
        )
        impulses.append(impulse)
    }

    public mutating func step(dt: Double) -> (pixelX: Int32, pixelY: Int32, isActive: Bool) {
        guard !impulses.isEmpty else {
            return (0, 0, false)
        }

        var stepDeltaX = 0.0
        var stepDeltaY = 0.0
        var remaining: [ScrollImpulse] = []
        remaining.reserveCapacity(impulses.count)

        for var impulse in impulses {
            impulse.elapsed += dt
            let t = min(1.0, impulse.elapsed / impulse.duration)
            let progress = impulse.curve.evaluate(t)
            let deltaProgress = progress - impulse.previousProgress
            impulse.previousProgress = progress

            stepDeltaX += impulse.totalX * deltaProgress
            stepDeltaY += impulse.totalY * deltaProgress

            if impulse.elapsed < impulse.duration {
                remaining.append(impulse)
            }
        }

        impulses = remaining

        let totalX = stepDeltaX + remainderX
        let totalY = stepDeltaY + remainderY

        let emitX = totalX.rounded()
        let emitY = totalY.rounded()

        remainderX = totalX - emitX
        remainderY = totalY - emitY

        if impulses.isEmpty {
            remainderX = 0.0
            remainderY = 0.0
        }

        return (Int32(emitX), Int32(emitY), !impulses.isEmpty)
    }

    public mutating func reset() {
        impulses.removeAll(keepingCapacity: false)
        remainderX = 0.0
        remainderY = 0.0
        consecutiveBoost = 1.0
    }
}
