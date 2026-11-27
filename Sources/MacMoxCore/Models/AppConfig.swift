import CoreGraphics
import Foundation

public enum ScrollCurve: String, CaseIterable, Codable, Identifiable, Sendable {
    case easeOutCubic
    case easeOutQuart
    case easeOutExpo
    case linear

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .easeOutCubic: return "Cubic (Balanced)"
        case .easeOutQuart: return "Quart (Snappy)"
        case .easeOutExpo: return "Expo (Silky Tail)"
        case .linear: return "Linear"
        }
    }

    public func evaluate(_ t: Double) -> Double {
        let clamped = min(max(t, 0.0), 1.0)
        switch self {
        case .easeOutCubic:
            let inv = 1.0 - clamped
            return 1.0 - inv * inv * inv
        case .easeOutQuart:
            let inv = 1.0 - clamped
            return 1.0 - inv * inv * inv * inv
        case .easeOutExpo:
            if clamped >= 1.0 { return 1.0 }
            return 1.0 - pow(2.0, -10.0 * clamped)
        case .linear:
            return clamped
        }
    }
}

public enum ModifierOption: String, CaseIterable, Codable, Identifiable, Sendable {
    case none
    case shift
    case option
    case control
    case command

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "Disabled"
        case .shift: return "⇧ Shift"
        case .option: return "⌥ Option"
        case .control: return "⌃ Control"
        case .command: return "⌘ Command"
        }
    }

    public func matches(_ flags: CGEventFlags) -> Bool {
        switch self {
        case .none: return false
        case .shift: return flags.contains(.maskShift)
        case .option: return flags.contains(.maskAlternate)
        case .control: return flags.contains(.maskControl)
        case .command: return flags.contains(.maskCommand)
        }
    }
}

public struct ScrollConfig: Codable, Equatable, Sendable {
    public var smoothScrollEnabled: Bool
    public var reverseVertical: Bool
    public var reverseHorizontal: Bool
    public var onlyDiscreteMouse: Bool
    public var stepPixels: Double
    public var durationSeconds: Double
    public var accelerationFactor: Double
    public var curve: ScrollCurve
    public var horizontalModifier: ModifierOption
    public var dashModifier: ModifierOption
    public var dashMultiplier: Double
    public var bypassModifier: ModifierOption
    public var dragToScrollSpeed: Double
    public var dragToScrollReverse: Bool

    public init(
        smoothScrollEnabled: Bool = true,
        reverseVertical: Bool = true,
        reverseHorizontal: Bool = false,
        onlyDiscreteMouse: Bool = true,
        stepPixels: Double = 48.0,
        durationSeconds: Double = 0.28,
        accelerationFactor: Double = 1.6,
        curve: ScrollCurve = .easeOutCubic,
        horizontalModifier: ModifierOption = .shift,
        dashModifier: ModifierOption = .option,
        dashMultiplier: Double = 3.0,
        bypassModifier: ModifierOption = .control,
        dragToScrollSpeed: Double = 2.0,
        dragToScrollReverse: Bool = false
    ) {
        self.smoothScrollEnabled = smoothScrollEnabled
        self.reverseVertical = reverseVertical
        self.reverseHorizontal = reverseHorizontal
        self.onlyDiscreteMouse = onlyDiscreteMouse
        self.stepPixels = stepPixels
        self.durationSeconds = durationSeconds
        self.accelerationFactor = accelerationFactor
        self.curve = curve
        self.horizontalModifier = horizontalModifier
        self.dashModifier = dashModifier
        self.dashMultiplier = dashMultiplier
        self.bypassModifier = bypassModifier
        self.dragToScrollSpeed = dragToScrollSpeed
        self.dragToScrollReverse = dragToScrollReverse
    }
}

public struct PointerConfig: Codable, Equatable, Sendable {
    public var manageSystemPointer: Bool
    public var disableAcceleration: Bool
    public var trackingSpeed: Double
    public var customSensitivityEnabled: Bool
    public var sensitivityMultiplier: Double
    public var restoreSystemOnQuit: Bool

    public init(
        manageSystemPointer: Bool = false,
        disableAcceleration: Bool = false,
        trackingSpeed: Double = 0.6875,
        customSensitivityEnabled: Bool = false,
        sensitivityMultiplier: Double = 1.0,
        restoreSystemOnQuit: Bool = true
    ) {
        self.manageSystemPointer = manageSystemPointer
        self.disableAcceleration = disableAcceleration
        self.trackingSpeed = trackingSpeed
        self.customSensitivityEnabled = customSensitivityEnabled
        self.sensitivityMultiplier = sensitivityMultiplier
        self.restoreSystemOnQuit = restoreSystemOnQuit
    }
}

public struct GeneralConfig: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    public var launchAtLogin: Bool
    public var hideDockIconWhenClosed: Bool
    public var startMinimized: Bool

    public init(
        isEnabled: Bool = true,
        launchAtLogin: Bool = false,
        hideDockIconWhenClosed: Bool = true,
        startMinimized: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.launchAtLogin = launchAtLogin
        self.hideDockIconWhenClosed = hideDockIconWhenClosed
        self.startMinimized = startMinimized
    }
}

public struct EffectiveAppBehavior: Equatable, Sendable {
    public let isEnabled: Bool
    public let allowSmoothScroll: Bool
    public let allowReverseScroll: Bool
    public let allowButtonRemapping: Bool

    public static let disabled = EffectiveAppBehavior(
        isEnabled: false,
        allowSmoothScroll: false,
        allowReverseScroll: false,
        allowButtonRemapping: false
    )
}

public struct AppConfig: Codable, Equatable, Sendable {
    public var general: GeneralConfig
    public var scroll: ScrollConfig
    public var pointer: PointerConfig
    public var buttonMappings: [Int: ButtonAction]
    public var exceptions: [AppException]

    public init(
        general: GeneralConfig = GeneralConfig(),
        scroll: ScrollConfig = ScrollConfig(),
        pointer: PointerConfig = PointerConfig(),
        buttonMappings: [Int: ButtonAction] = AppConfig.defaultButtonMappings,
        exceptions: [AppException] = []
    ) {
        self.general = general
        self.scroll = scroll
        self.pointer = pointer
        self.buttonMappings = buttonMappings
        self.exceptions = exceptions
    }

    public static let defaultButtonMappings: [Int: ButtonAction] = [
        MouseButtonID.middle.rawValue: .passthrough,
        MouseButtonID.sideBack.rawValue: .back,
        MouseButtonID.sideForward.rawValue: .forward,
        MouseButtonID.extra1.rawValue: .missionControl,
        MouseButtonID.extra2.rawValue: .passthrough
    ]

    public func mapping(for button: MouseButtonID) -> ButtonAction {
        buttonMappings[button.rawValue] ?? .passthrough
    }

    public mutating func setMapping(_ action: ButtonAction, for button: MouseButtonID) {
        buttonMappings[button.rawValue] = action
    }

    public func effectiveBehavior(for bundleIdentifier: String?) -> EffectiveAppBehavior {
        guard general.isEnabled else {
            return .disabled
        }
        guard let bundleIdentifier,
              let match = exceptions.first(where: { $0.bundleIdentifier == bundleIdentifier })
        else {
            return EffectiveAppBehavior(
                isEnabled: true,
                allowSmoothScroll: true,
                allowReverseScroll: true,
                allowButtonRemapping: true
            )
        }
        if match.disableCompletely {
            return .disabled
        }
        return EffectiveAppBehavior(
            isEnabled: true,
            allowSmoothScroll: !match.disableSmoothScroll,
            allowReverseScroll: !match.disableReverseScroll,
            allowButtonRemapping: !match.disableButtonRemapping
        )
    }
}
