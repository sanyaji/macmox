import CoreGraphics
import Foundation

public final class EventTapEngine {
    private let lock = NSLock()
    private var configSnapshot: AppConfig
    private var pointerScaler = PointerDeltaScaler()

    private let frontmostAppMonitor: FrontmostAppMonitor
    private let smoothScrollEngine: SmoothScrollEngine
    private let buttonRemapEngine: ButtonRemapEngine
    private let monitorBus: EventMonitorBus

    private var tapThread: Thread?
    private var tapRunLoop: CFRunLoop?
    private var eventTap: CFMachPort?
    private var isRunning = false

    public init(
        config: AppConfig,
        frontmostAppMonitor: FrontmostAppMonitor,
        smoothScrollEngine: SmoothScrollEngine,
        buttonRemapEngine: ButtonRemapEngine,
        monitorBus: EventMonitorBus
    ) {
        self.configSnapshot = config
        self.frontmostAppMonitor = frontmostAppMonitor
        self.smoothScrollEngine = smoothScrollEngine
        self.buttonRemapEngine = buttonRemapEngine
        self.monitorBus = monitorBus
    }

    deinit {
        stop()
    }

    public func updateConfig(_ config: AppConfig) {
        lock.lock()
        configSnapshot = config
        lock.unlock()
    }

    public func start() {
        lock.lock()
        guard !isRunning else {
            lock.unlock()
            return
        }
        isRunning = true
        lock.unlock()

        let thread = Thread { [weak self] in
            self?.runTapLoop()
        }
        thread.name = "com.sanyaji.macmox.eventtap"
        thread.qualityOfService = .userInteractive
        self.tapThread = thread
        thread.start()
    }

    public func stop() {
        lock.lock()
        let runLoop = tapRunLoop
        let tap = eventTap
        isRunning = false
        tapRunLoop = nil
        eventTap = nil
        lock.unlock()

        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoop {
            CFRunLoopStop(runLoop)
        }
        tapThread = nil
    }

    private func currentConfig() -> AppConfig {
        lock.lock()
        defer { lock.unlock() }
        return configSnapshot
    }

    private func runTapLoop() {
        let mask: CGEventMask =
            (1 << CGEventType.scrollWheel.rawValue) |
            (1 << CGEventType.otherMouseDown.rawValue) |
            (1 << CGEventType.otherMouseUp.rawValue) |
            (1 << CGEventType.otherMouseDragged.rawValue) |
            (1 << CGEventType.mouseMoved.rawValue) |
            (1 << CGEventType.leftMouseDragged.rawValue) |
            (1 << CGEventType.rightMouseDragged.rawValue)

        let userInfo = Unmanaged.passUnretained(self).toOpaque()
        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let engine = Unmanaged<EventTapEngine>.fromOpaque(refcon).takeUnretainedValue()
            return engine.handleEvent(proxy: proxy, type: type, event: event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: userInfo
        ) else {
            lock.lock()
            isRunning = false
            lock.unlock()
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        let runLoop = CFRunLoopGetCurrent()

        lock.lock()
        self.eventTap = tap
        self.tapRunLoop = runLoop
        lock.unlock()

        CFRunLoopAddSource(runLoop, source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        CFRunLoopRun()
    }

    private func handleEvent(
        proxy: CGEventTapProxy,
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            lock.lock()
            let tap = eventTap
            lock.unlock()
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        if event.getIntegerValueField(.eventSourceUserData) == macMoxEventTag {
            return Unmanaged.passUnretained(event)
        }

        let config = currentConfig()
        let appInfo = frontmostAppMonitor.snapshot()
        let behavior = config.effectiveBehavior(for: appInfo.bundleID)

        guard behavior.isEnabled else {
            return Unmanaged.passUnretained(event)
        }

        switch type {
        case .scrollWheel:
            return handleScrollWheel(
                event: event,
                config: config.scroll,
                behavior: behavior,
                appName: appInfo.appName
            )

        case .otherMouseDown, .otherMouseUp, .otherMouseDragged:
            return handleOtherMouse(
                type: type,
                event: event,
                config: config,
                behavior: behavior,
                appName: appInfo.appName
            )

        case .mouseMoved, .leftMouseDragged, .rightMouseDragged:
            return handlePointerMove(
                event: event,
                config: config
            )

        default:
            return Unmanaged.passUnretained(event)
        }
    }

    private func handleScrollWheel(
        event: CGEvent,
        config: ScrollConfig,
        behavior: EffectiveAppBehavior,
        appName: String
    ) -> Unmanaged<CGEvent>? {
        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        let scrollPhase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
        let momentumPhase = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
        let isTrackpadLike = isContinuous || scrollPhase != 0 || momentumPhase != 0

        if config.onlyDiscreteMouse && isTrackpadLike {
            if monitorBus.shouldCaptureEvents {
                let dy = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1)
                let dx = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis2)
                monitorBus.record(
                    MonitoredMouseEvent(
                        kind: "Scroll",
                        detail: String(format: "ΔY: %.1f, ΔX: %.1f", dy, dx),
                        sourceDevice: "Trackpad / Continuous",
                        appName: appName,
                        actionTaken: "Passthrough"
                    )
                )
            }
            return Unmanaged.passUnretained(event)
        }

        if config.bypassModifier.matches(event.flags) {
            if monitorBus.shouldCaptureEvents {
                monitorBus.record(
                    MonitoredMouseEvent(
                        kind: "Scroll",
                        detail: "Bypass modifier held",
                        sourceDevice: "Mouse",
                        appName: appName,
                        actionTaken: "Bypassed"
                    )
                )
            }
            return Unmanaged.passUnretained(event)
        }

        var deltaY = Double(event.getIntegerValueField(.scrollWheelEventDeltaAxis1))
        var deltaX = Double(event.getIntegerValueField(.scrollWheelEventDeltaAxis2))

        if deltaY == 0 && deltaX == 0 {
            deltaY = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1) / 10.0
            deltaX = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis2) / 10.0
        }

        guard deltaY != 0 || deltaX != 0 else {
            return Unmanaged.passUnretained(event)
        }

        if config.horizontalModifier.matches(event.flags) && deltaY != 0 {
            deltaX = deltaY
            deltaY = 0
        }

        if behavior.allowReverseScroll {
            if config.reverseVertical {
                deltaY = -deltaY
            }
            if config.reverseHorizontal {
                deltaX = -deltaX
            }
        }

        if config.dashModifier.matches(event.flags) {
            deltaX *= config.dashMultiplier
            deltaY *= config.dashMultiplier
        }

        if config.smoothScrollEnabled && behavior.allowSmoothScroll {
            smoothScrollEngine.enqueue(deltaX: deltaX, deltaY: deltaY, config: config)
            if monitorBus.shouldCaptureEvents {
                monitorBus.record(
                    MonitoredMouseEvent(
                        kind: "Scroll",
                        detail: String(format: "Ticks Y: %.1f, X: %.1f", deltaY, deltaX),
                        sourceDevice: isTrackpadLike ? "Continuous" : "Mouse",
                        appName: appName,
                        actionTaken: "Smooth Scroll"
                    )
                )
            }
            return nil
        } else {
            event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: Int64(deltaY.rounded()))
            event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: Int64(deltaX.rounded()))
            if monitorBus.shouldCaptureEvents {
                monitorBus.record(
                    MonitoredMouseEvent(
                        kind: "Scroll",
                        detail: String(format: "Step Y: %.1f, X: %.1f", deltaY, deltaX),
                        sourceDevice: isTrackpadLike ? "Continuous" : "Mouse",
                        appName: appName,
                        actionTaken: behavior.allowReverseScroll && (config.reverseVertical || config.reverseHorizontal)
                            ? "Reversed"
                            : "Modified"
                    )
                )
            }
            return Unmanaged.passUnretained(event)
        }
    }

    private func handleOtherMouse(
        type: CGEventType,
        event: CGEvent,
        config: AppConfig,
        behavior: EffectiveAppBehavior,
        appName: String
    ) -> Unmanaged<CGEvent>? {
        let buttonNumber = Int(event.getIntegerValueField(.mouseEventButtonNumber))
        let action = behavior.allowButtonRemapping
            ? (config.buttonMappings[buttonNumber] ?? .passthrough)
            : .passthrough

        if type == .otherMouseDown && monitorBus.shouldCaptureEvents {
            monitorBus.record(
                MonitoredMouseEvent(
                    kind: "Button \(buttonNumber)",
                    detail: MouseButtonID(rawValue: buttonNumber)?.displayName ?? "Extra Button #\(buttonNumber)",
                    sourceDevice: "Mouse",
                    appName: appName,
                    actionTaken: action.displayName,
                    buttonNumber: buttonNumber
                )
            )
        }

        let swallowed = buttonRemapEngine.handleButtonEvent(
            type: type,
            buttonNumber: buttonNumber,
            location: event.location,
            action: action,
            scrollConfig: config.scroll
        )
        return swallowed ? nil : Unmanaged.passUnretained(event)
    }

    private func handlePointerMove(
        event: CGEvent,
        config: AppConfig
    ) -> Unmanaged<CGEvent>? {
        if buttonRemapEngine.isDraggingToScroll {
            if buttonRemapEngine.handleDragMove(location: event.location, scrollConfig: config.scroll) {
                return nil
            }
        }

        guard config.pointer.customSensitivityEnabled else {
            return Unmanaged.passUnretained(event)
        }

        let mult = config.pointer.sensitivityMultiplier
        guard abs(mult - 1.0) > 0.001 else {
            return Unmanaged.passUnretained(event)
        }

        let rawDX = event.getDoubleValueField(.mouseEventDeltaX)
        let rawDY = event.getDoubleValueField(.mouseEventDeltaY)
        guard rawDX != 0 || rawDY != 0 else {
            return Unmanaged.passUnretained(event)
        }

        lock.lock()
        let scaled = pointerScaler.scale(dx: rawDX, dy: rawDY, multiplier: mult)
        lock.unlock()

        let extraX = scaled.dx - rawDX
        let extraY = scaled.dy - rawDY

        let currentLoc = event.location
        let proposed = CGPoint(x: currentLoc.x + CGFloat(extraX), y: currentLoc.y + CGFloat(extraY))
        let clamped = clampPointToActiveDisplays(proposed)

        event.location = clamped
        event.setDoubleValueField(.mouseEventDeltaX, value: scaled.dx)
        event.setDoubleValueField(.mouseEventDeltaY, value: scaled.dy)
        return Unmanaged.passUnretained(event)
    }

    private func clampPointToActiveDisplays(_ point: CGPoint) -> CGPoint {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else {
            return point
        }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &displays, &count) == .success else {
            return point
        }

        for display in displays {
            let bounds = CGDisplayBounds(display)
            if bounds.contains(point) {
                return point
            }
        }

        let mainBounds = CGDisplayBounds(CGMainDisplayID())
        let clampedX = min(max(point.x, mainBounds.minX), mainBounds.maxX - 1)
        let clampedY = min(max(point.y, mainBounds.minY), mainBounds.maxY - 1)
        return CGPoint(x: clampedX, y: clampedY)
    }
}
