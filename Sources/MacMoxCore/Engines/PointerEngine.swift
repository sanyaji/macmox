import CoreGraphics
import Foundation
import IOKit
import IOKit.hidsystem

public struct PointerDeltaScaler: Sendable {
    private var remainderX: Double = 0.0
    private var remainderY: Double = 0.0

    public init() {}

    public mutating func scale(dx: Double, dy: Double, multiplier: Double) -> (dx: Double, dy: Double) {
        let rawX = dx * multiplier + remainderX
        let rawY = dy * multiplier + remainderY

        let outX = rawX.rounded(.towardZero)
        let outY = rawY.rounded(.towardZero)

        remainderX = rawX - outX
        remainderY = rawY - outY

        return (outX, outY)
    }

    public mutating func reset() {
        remainderX = 0.0
        remainderY = 0.0
    }
}

public final class PointerEngine: ObservableObject {
    @Published public private(set) var currentSystemAcceleration: Double?
    @Published public private(set) var originalSystemAcceleration: Double?
    private let isPreview: Bool

    public init() {
        self.isPreview = false
        let current = readSystemMouseAcceleration()
        self.currentSystemAcceleration = current
        self.originalSystemAcceleration = current
    }

    public init(previewAcceleration: Double) {
        self.isPreview = true
        self.currentSystemAcceleration = previewAcceleration
        self.originalSystemAcceleration = previewAcceleration
    }

    public func refreshSystemAcceleration() {
        guard !isPreview else { return }
        let value = readSystemMouseAcceleration()
        DispatchQueue.main.async { [weak self] in
            self?.currentSystemAcceleration = value
        }
    }

    public func apply(config: PointerConfig, enabled: Bool) {
        if originalSystemAcceleration == nil {
            originalSystemAcceleration = readSystemMouseAcceleration()
        }

        if enabled && config.manageSystemPointer {
            let target = config.disableAcceleration ? -1.0 : config.trackingSpeed
            _ = setSystemMouseAcceleration(target)
        } else if let original = originalSystemAcceleration {
            _ = setSystemMouseAcceleration(original)
        }
        refreshSystemAcceleration()
    }

    public func restoreOriginalIfNeeded(config: PointerConfig) {
        guard config.restoreSystemOnQuit,
              config.manageSystemPointer,
              let original = originalSystemAcceleration
        else { return }
        _ = setSystemMouseAcceleration(original)
    }

    @discardableResult
    public func restoreSystemDefaultNow() -> Bool {
        let target = originalSystemAcceleration ?? 0.6875
        let ok = setSystemMouseAcceleration(target)
        refreshSystemAcceleration()
        return ok
    }

    public func readSystemMouseAcceleration() -> Double? {
        guard let connect = openHIDSystemConnect() else { return nil }
        defer { IOServiceClose(connect) }

        var acceleration: Double = 0.0
        let kr = IOHIDGetAccelerationWithKey(
            connect,
            kIOHIDMouseAccelerationType as CFString,
            &acceleration
        )
        return kr == KERN_SUCCESS ? acceleration : nil
    }

    @discardableResult
    public func setSystemMouseAcceleration(_ value: Double) -> Bool {
        guard let connect = openHIDSystemConnect() else { return false }
        defer { IOServiceClose(connect) }

        let kr = IOHIDSetAccelerationWithKey(
            connect,
            kIOHIDMouseAccelerationType as CFString,
            value
        )
        return kr == KERN_SUCCESS
    }

    private func openHIDSystemConnect() -> io_connect_t? {
        guard let matching = IOServiceMatching(kIOHIDSystemClass) else { return nil }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        var connect: io_connect_t = 0
        let kr = IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connect)
        guard kr == KERN_SUCCESS else { return nil }
        return connect
    }
}
