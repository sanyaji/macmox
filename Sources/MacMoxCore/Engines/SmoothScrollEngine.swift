import CoreGraphics
import Foundation

public let macMoxEventTag: Int64 = 0x4D41434D4F58

public final class SmoothScrollEngine {
    private let queue = DispatchQueue(label: "com.sanyaji.macmox.smoothscroll", qos: .userInteractive)
    private var timer: DispatchSourceTimer?
    private var isTimerRunning = false
    private var accumulator = SmoothScrollAccumulator()
    private var lastStepTime: CFAbsoluteTime = 0

    private let frameInterval: TimeInterval = 1.0 / 120.0

    public init() {
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: queue)
        timer.schedule(deadline: .now(), repeating: frameInterval, leeway: .milliseconds(1))
        timer.setEventHandler { [weak self] in
            self?.tick()
        }
        self.timer = timer
    }

    deinit {
        if let timer {
            if !isTimerRunning {
                timer.resume()
            }
            timer.cancel()
        }
    }

    public func enqueue(deltaX: Double, deltaY: Double, config: ScrollConfig) {
        let now = CFAbsoluteTimeGetCurrent()
        queue.async { [weak self] in
            guard let self else { return }
            self.accumulator.addTick(deltaX: deltaX, deltaY: deltaY, now: now, config: config)
            self.startTimerIfNeeded(now: now)
        }
    }

    public func reset() {
        queue.async { [weak self] in
            guard let self else { return }
            self.accumulator.reset()
            self.stopTimerIfRunning()
        }
    }

    public func emitDragScroll(pixelX: Int32, pixelY: Int32) {
        guard pixelX != 0 || pixelY != 0 else { return }
        postScrollEvent(pixelX: pixelX, pixelY: pixelY)
    }

    private func startTimerIfNeeded(now: CFAbsoluteTime) {
        guard !isTimerRunning, let timer else { return }
        lastStepTime = now
        isTimerRunning = true
        timer.resume()
    }

    private func stopTimerIfRunning() {
        guard isTimerRunning, let timer else { return }
        isTimerRunning = false
        timer.suspend()
    }

    private func tick() {
        let now = CFAbsoluteTimeGetCurrent()
        let dt = min(max(now - lastStepTime, 0.001), 0.05)
        lastStepTime = now

        let result = accumulator.step(dt: dt)
        if result.pixelX != 0 || result.pixelY != 0 {
            postScrollEvent(pixelX: result.pixelX, pixelY: result.pixelY)
        }
        if !result.isActive {
            stopTimerIfRunning()
        }
    }

    private func postScrollEvent(pixelX: Int32, pixelY: Int32) {
        guard let event = CGEvent(
            scrollWheelEvent2Source: nil,
            units: .pixel,
            wheelCount: 2,
            wheel1: pixelY,
            wheel2: pixelX,
            wheel3: 0
        ) else { return }

        event.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)
        event.post(tap: .cghidEventTap)
    }
}
