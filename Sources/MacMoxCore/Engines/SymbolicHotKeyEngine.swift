import Carbon
import CoreGraphics
import Darwin
import Foundation

public enum SymbolicHotKeyID: Int32, CaseIterable, Sendable {
    case missionControl = 32
    case appExpose = 33
    case showDesktop = 36
    case spaceLeft = 79
    case spaceRight = 81

    public var defaultKeyCode: UInt16 {
        switch self {
        case .missionControl: return UInt16(kVK_UpArrow)
        case .appExpose: return UInt16(kVK_DownArrow)
        case .showDesktop: return UInt16(kVK_F11)
        case .spaceLeft: return UInt16(kVK_LeftArrow)
        case .spaceRight: return UInt16(kVK_RightArrow)
        }
    }

    public var defaultModifiers: UInt64 {
        switch self {
        case .showDesktop:
            return CGEventFlags.maskSecondaryFn.rawValue
        case .missionControl, .appExpose, .spaceLeft, .spaceRight:
            return CGEventFlags.maskControl.rawValue | CGEventFlags.maskSecondaryFn.rawValue
        }
    }
}

public struct ResolvedSymbolicHotKey: Equatable, Sendable {
    public let keyCode: UInt16
    public let modifiers: UInt64
    public let wasEnabled: Bool

    public init(keyCode: UInt16, modifiers: UInt64, wasEnabled: Bool) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.wasEnabled = wasEnabled
    }
}

public func enrichFlagsForKeyCode(_ keyCode: UInt16, flags: CGEventFlags) -> CGEventFlags {
    var result = flags
    let keyInt = Int(keyCode)
    let needsFnKeys: Set<Int> = [
        kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow,
        kVK_Home, kVK_End, kVK_PageUp, kVK_PageDown, kVK_ForwardDelete,
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8,
        kVK_F9, kVK_F10, kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15,
        kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20
    ]
    if needsFnKeys.contains(keyInt) {
        result.insert(.maskSecondaryFn)
    }
    return result
}

public final class SymbolicHotKeyEngine {
    private typealias GetHotKeyValueFn = @convention(c) (
        Int32,
        UnsafeMutablePointer<UInt16>,
        UnsafeMutablePointer<UInt16>,
        UnsafeMutablePointer<UInt64>
    ) -> Int32

    private typealias IsHotKeyEnabledFn = @convention(c) (Int32) -> Bool
    private typealias SetHotKeyEnabledFn = @convention(c) (Int32, Bool) -> Int32
    private typealias CoreDockSendNotificationFn = @convention(c) (CFString, UnsafeMutableRawPointer?) -> Void

    private let appServicesHandle: UnsafeMutableRawPointer?
    private let getHotKeyValue: GetHotKeyValueFn?
    private let isHotKeyEnabled: IsHotKeyEnabledFn?
    private let setHotKeyEnabled: SetHotKeyEnabledFn?
    private let coreDockNotify: CoreDockSendNotificationFn?

    public init() {
        let path = "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
        let handle = dlopen(path, RTLD_LAZY)
        self.appServicesHandle = handle

        if let handle {
            if let sym = dlsym(handle, "CGSGetSymbolicHotKeyValue") {
                self.getHotKeyValue = unsafeBitCast(sym, to: GetHotKeyValueFn.self)
            } else {
                self.getHotKeyValue = nil
            }
            if let sym = dlsym(handle, "CGSIsSymbolicHotKeyEnabled") {
                self.isHotKeyEnabled = unsafeBitCast(sym, to: IsHotKeyEnabledFn.self)
            } else {
                self.isHotKeyEnabled = nil
            }
            if let sym = dlsym(handle, "CGSSetSymbolicHotKeyEnabled") {
                self.setHotKeyEnabled = unsafeBitCast(sym, to: SetHotKeyEnabledFn.self)
            } else {
                self.setHotKeyEnabled = nil
            }
            if let sym = dlsym(handle, "CoreDockSendNotification") {
                self.coreDockNotify = unsafeBitCast(sym, to: CoreDockSendNotificationFn.self)
            } else {
                self.coreDockNotify = nil
            }
        } else {
            self.getHotKeyValue = nil
            self.isHotKeyEnabled = nil
            self.setHotKeyEnabled = nil
            self.coreDockNotify = nil
        }
    }

    deinit {
        if let appServicesHandle {
            dlclose(appServicesHandle)
        }
    }

    public func resolve(_ id: SymbolicHotKeyID) -> ResolvedSymbolicHotKey {
        var charCode: UInt16 = 0
        var virtualKey: UInt16 = 0
        var modifiers: UInt64 = 0

        let enabled = isHotKeyEnabled?(id.rawValue) ?? true

        if let getHotKeyValue {
            let err = getHotKeyValue(id.rawValue, &charCode, &virtualKey, &modifiers)
            if err == 0 && virtualKey != 0xFFFF {
                let enriched = enrichFlagsForKeyCode(virtualKey, flags: CGEventFlags(rawValue: modifiers))
                return ResolvedSymbolicHotKey(
                    keyCode: virtualKey,
                    modifiers: enriched.rawValue,
                    wasEnabled: enabled
                )
            }
        }

        return ResolvedSymbolicHotKey(
            keyCode: id.defaultKeyCode,
            modifiers: id.defaultModifiers,
            wasEnabled: enabled
        )
    }

    @discardableResult
    public func sendCoreDockNotification(_ name: String) -> Bool {
        guard let coreDockNotify else { return false }
        coreDockNotify(name as CFString, nil)
        return true
    }

    public func trigger(_ id: SymbolicHotKeyID, on queue: DispatchQueue) {
        queue.async { [weak self] in
            guard let self else { return }
            let resolved = self.resolve(id)

            if !resolved.wasEnabled {
                _ = self.setHotKeyEnabled?(id.rawValue, true)
            }

            let source = CGEventSource(stateID: .privateState)
            let flags = CGEventFlags(rawValue: resolved.modifiers)

            if let down = CGEvent(keyboardEventSource: source, virtualKey: resolved.keyCode, keyDown: true),
               let up = CGEvent(keyboardEventSource: source, virtualKey: resolved.keyCode, keyDown: false) {
                down.flags = flags
                up.flags = flags
                down.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)
                up.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)

                down.post(tap: .cghidEventTap)
                queue.asyncAfter(deadline: .now() + 0.015) {
                    up.post(tap: .cghidEventTap)
                }
            }

            if !resolved.wasEnabled {
                queue.asyncAfter(deadline: .now() + 0.20) { [weak self] in
                    _ = self?.setHotKeyEnabled?(id.rawValue, false)
                }
            }
        }
    }
}
