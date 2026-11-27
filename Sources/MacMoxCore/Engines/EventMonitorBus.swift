import Foundation

public struct MonitoredMouseEvent: Identifiable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let kind: String
    public let detail: String
    public let sourceDevice: String
    public let appName: String
    public let actionTaken: String
    public let buttonNumber: Int?

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        kind: String,
        detail: String,
        sourceDevice: String,
        appName: String,
        actionTaken: String,
        buttonNumber: Int? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.detail = detail
        self.sourceDevice = sourceDevice
        self.appName = appName
        self.actionTaken = actionTaken
        self.buttonNumber = buttonNumber
    }
}

public final class EventMonitorBus: ObservableObject {
    @Published public private(set) var events: [MonitoredMouseEvent] = []
    @Published public var lastDetectedButton: MouseButtonID?
    @Published public var isPaused: Bool = false

    private let lock = NSLock()
    private var monitoringEnabled = false
    private var buttonDetectEnabled = false
    private let maxEntries = 150

    public init() {}

    public init(previewEvents: [MonitoredMouseEvent], detectedButton: MouseButtonID? = nil) {
        self.events = previewEvents
        self.lastDetectedButton = detectedButton
    }

    public func setMonitoring(_ enabled: Bool) {
        lock.lock()
        monitoringEnabled = enabled
        lock.unlock()
    }

    public func setButtonDetection(_ enabled: Bool) {
        lock.lock()
        buttonDetectEnabled = enabled
        lock.unlock()
    }

    public var shouldCaptureEvents: Bool {
        lock.lock()
        defer { lock.unlock() }
        return monitoringEnabled || buttonDetectEnabled
    }

    public func clear() {
        DispatchQueue.main.async { [weak self] in
            self?.events.removeAll()
        }
    }

    public func record(_ event: MonitoredMouseEvent) {
        lock.lock()
        let monitorOn = monitoringEnabled
        let detectOn = buttonDetectEnabled
        lock.unlock()

        guard monitorOn || detectOn else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if detectOn, let btnNum = event.buttonNumber, let buttonID = MouseButtonID(rawValue: btnNum) {
                self.lastDetectedButton = buttonID
            }
            if monitorOn && !self.isPaused {
                self.events.insert(event, at: 0)
                if self.events.count > self.maxEntries {
                    self.events.removeLast(self.events.count - self.maxEntries)
                }
            }
        }
    }
}
