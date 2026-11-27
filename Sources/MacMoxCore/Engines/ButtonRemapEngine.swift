import AppKit
import Carbon
import CoreGraphics
import Foundation

public final class ButtonRemapEngine {
    private let smoothScrollEngine: SmoothScrollEngine
    private let symbolicHotKey = SymbolicHotKeyEngine()
    private let actionQueue = DispatchQueue(label: "com.sanyaji.macmox.actions", qos: .userInteractive)

    private var activeDragButton: Int?
    private var dragLastLocation: CGPoint = .zero
    private var dragAccumulatedDistance: Double = 0.0
    private var dragRemainderX: Double = 0.0
    private var dragRemainderY: Double = 0.0
    private var hasDraggedBeyondThreshold = false
    private let lock = NSLock()

    public init(smoothScrollEngine: SmoothScrollEngine) {
        self.smoothScrollEngine = smoothScrollEngine
    }

    public var isDraggingToScroll: Bool {
        lock.lock()
        defer { lock.unlock() }
        return activeDragButton != nil
    }

    /// Handles an otherMouseDown/otherMouseUp/otherMouseDragged event mapped to an action.
    /// Returns true if the event should be swallowed (not passed to target apps).
    public func handleButtonEvent(
        type: CGEventType,
        buttonNumber: Int,
        location: CGPoint,
        action: ButtonAction,
        scrollConfig: ScrollConfig
    ) -> Bool {
        if action == .passthrough {
            return false
        }
        if action == .disabled {
            return true
        }

        if action == .dragToScroll {
            return handleDragToScrollButton(
                type: type,
                buttonNumber: buttonNumber,
                location: location,
                scrollConfig: scrollConfig
            )
        }

        switch type {
        case .otherMouseDown:
            perform(action, at: location)
            return true
        case .otherMouseUp, .otherMouseDragged:
            return true
        default:
            return false
        }
    }

    public func handleDragMove(location: CGPoint, scrollConfig: ScrollConfig) -> Bool {
        lock.lock()
        guard activeDragButton != nil else {
            lock.unlock()
            return false
        }
        let dx = Double(location.x - dragLastLocation.x)
        let dy = Double(location.y - dragLastLocation.y)
        dragLastLocation = location
        dragAccumulatedDistance += hypot(dx, dy)
        if dragAccumulatedDistance > 4.0 {
            hasDraggedBeyondThreshold = true
        }
        let shouldScroll = hasDraggedBeyondThreshold

        let direction = scrollConfig.dragToScrollReverse ? -1.0 : 1.0
        let speed = scrollConfig.dragToScrollSpeed * direction
        let scaledX = dx * speed + dragRemainderX
        let scaledY = -dy * speed + dragRemainderY

        let emitX = scaledX.rounded()
        let emitY = scaledY.rounded()
        dragRemainderX = scaledX - emitX
        dragRemainderY = scaledY - emitY
        lock.unlock()

        if shouldScroll {
            smoothScrollEngine.emitDragScroll(pixelX: Int32(emitX), pixelY: Int32(emitY))
        }
        return true
    }

    private func handleDragToScrollButton(
        type: CGEventType,
        buttonNumber: Int,
        location: CGPoint,
        scrollConfig: ScrollConfig
    ) -> Bool {
        switch type {
        case .otherMouseDown:
            lock.lock()
            activeDragButton = buttonNumber
            dragLastLocation = location
            dragAccumulatedDistance = 0.0
            dragRemainderX = 0.0
            dragRemainderY = 0.0
            hasDraggedBeyondThreshold = false
            lock.unlock()
            return true

        case .otherMouseDragged:
            return handleDragMove(location: location, scrollConfig: scrollConfig)

        case .otherMouseUp:
            lock.lock()
            let wasDragged = hasDraggedBeyondThreshold
            let wasButton = activeDragButton
            activeDragButton = nil
            dragRemainderX = 0.0
            dragRemainderY = 0.0
            lock.unlock()

            if !wasDragged && wasButton == MouseButtonID.middle.rawValue {
                postMiddleClick(at: location)
            }
            return true

        default:
            return false
        }
    }

    public func perform(_ action: ButtonAction, at location: CGPoint) {
        switch action {
        case .passthrough, .disabled, .dragToScroll:
            break
        case .middleClick:
            postMiddleClick(at: location)
        case .back:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_LeftBracket), flags: .maskCommand)
        case .forward:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_RightBracket), flags: .maskCommand)
        case .missionControl:
            if !symbolicHotKey.sendCoreDockNotification("com.apple.expose.awake") {
                symbolicHotKey.trigger(.missionControl, on: actionQueue)
            }
        case .appExpose:
            if !symbolicHotKey.sendCoreDockNotification("com.apple.expose.front.awake") {
                symbolicHotKey.trigger(.appExpose, on: actionQueue)
            }
        case .showDesktop:
            if !symbolicHotKey.sendCoreDockNotification("com.apple.showdesktop.awake") {
                symbolicHotKey.trigger(.showDesktop, on: actionQueue)
            }
        case .spaceLeft:
            symbolicHotKey.trigger(.spaceLeft, on: actionQueue)
        case .spaceRight:
            symbolicHotKey.trigger(.spaceRight, on: actionQueue)
        case .launchpad:
            openSystemApp(paths: [
                "/System/Applications/Launchpad.app",
                "/System/Applications/Apps.app"
            ])
        case .spotlight:
            postKeyCombo(keyCode: UInt16(kVK_Space), flags: .maskCommand)
        case .copy:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_C), flags: .maskCommand)
        case .paste:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_V), flags: .maskCommand)
        case .cut:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_X), flags: .maskCommand)
        case .undo:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_Z), flags: .maskCommand)
        case .redo:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_Z), flags: [.maskCommand, .maskShift])
        case .newTab:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_T), flags: .maskCommand)
        case .closeTab:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_W), flags: .maskCommand)
        case .reopenTab:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_T), flags: [.maskCommand, .maskShift])
        case .refresh:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_R), flags: .maskCommand)
        case .zoomIn:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_Equal), flags: .maskCommand)
        case .zoomOut:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_Minus), flags: .maskCommand)
        case .zoomReset:
            postKeyCombo(keyCode: UInt16(kVK_ANSI_0), flags: .maskCommand)
        case .playPause:
            postMediaKey(16) // NX_KEYTYPE_PLAY
        case .nextTrack:
            postMediaKey(17) // NX_KEYTYPE_NEXT
        case .previousTrack:
            postMediaKey(18) // NX_KEYTYPE_PREVIOUS
        case .volumeUp:
            postMediaKey(0)  // NX_KEYTYPE_SOUND_UP
        case .volumeDown:
            postMediaKey(1)  // NX_KEYTYPE_SOUND_DOWN
        case .volumeMute:
            postMediaKey(7)  // NX_KEYTYPE_MUTE
        case .customShortcut(let shortcut):
            postKeyCombo(keyCode: shortcut.keyCode, flags: shortcut.cgFlags)
        }
    }

    private func postKeyCombo(keyCode: UInt16, flags: CGEventFlags) {
        let enrichedFlags = enrichFlagsForKeyCode(keyCode, flags: flags)
        actionQueue.async { [actionQueue] in
            let source = CGEventSource(stateID: .privateState)
            guard let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
                  let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
            else { return }

            down.flags = enrichedFlags
            up.flags = enrichedFlags
            down.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)
            up.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)

            down.post(tap: .cghidEventTap)
            actionQueue.asyncAfter(deadline: .now() + 0.010) {
                up.post(tap: .cghidEventTap)
            }
        }
    }

    private func postMiddleClick(at location: CGPoint) {
        guard let down = CGEvent(
            mouseEventSource: nil,
            mouseType: .otherMouseDown,
            mouseCursorPosition: location,
            mouseButton: .center
        ),
        let up = CGEvent(
            mouseEventSource: nil,
            mouseType: .otherMouseUp,
            mouseCursorPosition: location,
            mouseButton: .center
        ) else { return }

        down.setIntegerValueField(.mouseEventButtonNumber, value: 2)
        up.setIntegerValueField(.mouseEventButtonNumber, value: 2)
        down.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)
        up.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)

        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private func postMediaKey(_ key: Int) {
        func send(down: Bool) {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xA00 : 0xB00)
            let data1 = (key << 16) | ((down ? 0xA : 0xB) << 8)
            guard let nsEvent = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: flags,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: data1,
                data2: -1
            ),
            let cgEvent = nsEvent.cgEvent else { return }
            cgEvent.setIntegerValueField(.eventSourceUserData, value: macMoxEventTag)
            cgEvent.post(tap: .cghidEventTap)
        }
        send(down: true)
        send(down: false)
    }

    private func openSystemApp(paths: [String]) {
        DispatchQueue.main.async {
            for path in paths {
                let url = URL(fileURLWithPath: path)
                if FileManager.default.fileExists(atPath: path) {
                    NSWorkspace.shared.open(url)
                    return
                }
            }
        }
    }
}
