import Carbon
import CoreGraphics
import Foundation

public struct CustomShortcut: Codable, Equatable, Hashable, Sendable {
    public var keyCode: UInt16
    public var modifiersRawValue: UInt64
    public var displayString: String

    public init(keyCode: UInt16, modifiersRawValue: UInt64, displayString: String) {
        self.keyCode = keyCode
        self.modifiersRawValue = modifiersRawValue
        self.displayString = displayString
    }

    public init(keyCode: UInt16, flags: CGEventFlags) {
        let mask: CGEventFlags = [.maskCommand, .maskShift, .maskAlternate, .maskControl]
        let cleanFlags = flags.intersection(mask)
        self.keyCode = keyCode
        self.modifiersRawValue = cleanFlags.rawValue
        self.displayString = CustomShortcut.formatDisplay(keyCode: keyCode, flags: cleanFlags)
    }

    public var cgFlags: CGEventFlags {
        CGEventFlags(rawValue: modifiersRawValue)
    }

    public static func formatDisplay(keyCode: UInt16, flags: CGEventFlags) -> String {
        var parts = ""
        if flags.contains(.maskControl) { parts += "⌃" }
        if flags.contains(.maskAlternate) { parts += "⌥" }
        if flags.contains(.maskShift) { parts += "⇧" }
        if flags.contains(.maskCommand) { parts += "⌘" }
        parts += keyCodeDisplayName(keyCode)
        return parts
    }
}

public func keyCodeDisplayName(_ keyCode: UInt16) -> String {
    switch Int(keyCode) {
    case kVK_ANSI_A: return "A"
    case kVK_ANSI_B: return "B"
    case kVK_ANSI_C: return "C"
    case kVK_ANSI_D: return "D"
    case kVK_ANSI_E: return "E"
    case kVK_ANSI_F: return "F"
    case kVK_ANSI_G: return "G"
    case kVK_ANSI_H: return "H"
    case kVK_ANSI_I: return "I"
    case kVK_ANSI_J: return "J"
    case kVK_ANSI_K: return "K"
    case kVK_ANSI_L: return "L"
    case kVK_ANSI_M: return "M"
    case kVK_ANSI_N: return "N"
    case kVK_ANSI_O: return "O"
    case kVK_ANSI_P: return "P"
    case kVK_ANSI_Q: return "Q"
    case kVK_ANSI_R: return "R"
    case kVK_ANSI_S: return "S"
    case kVK_ANSI_T: return "T"
    case kVK_ANSI_U: return "U"
    case kVK_ANSI_V: return "V"
    case kVK_ANSI_W: return "W"
    case kVK_ANSI_X: return "X"
    case kVK_ANSI_Y: return "Y"
    case kVK_ANSI_Z: return "Z"
    case kVK_ANSI_0: return "0"
    case kVK_ANSI_1: return "1"
    case kVK_ANSI_2: return "2"
    case kVK_ANSI_3: return "3"
    case kVK_ANSI_4: return "4"
    case kVK_ANSI_5: return "5"
    case kVK_ANSI_6: return "6"
    case kVK_ANSI_7: return "7"
    case kVK_ANSI_8: return "8"
    case kVK_ANSI_9: return "9"
    case kVK_ANSI_Minus: return "-"
    case kVK_ANSI_Equal: return "="
    case kVK_ANSI_LeftBracket: return "["
    case kVK_ANSI_RightBracket: return "]"
    case kVK_ANSI_Backslash: return "\\"
    case kVK_ANSI_Semicolon: return ";"
    case kVK_ANSI_Quote: return "'"
    case kVK_ANSI_Comma: return ","
    case kVK_ANSI_Period: return "."
    case kVK_ANSI_Slash: return "/"
    case kVK_ANSI_Grave: return "`"
    case kVK_Return: return "↩"
    case kVK_Tab: return "⇥"
    case kVK_Space: return "Space"
    case kVK_Delete: return "⌫"
    case kVK_ForwardDelete: return "⌦"
    case kVK_Escape: return "⎋"
    case kVK_LeftArrow: return "←"
    case kVK_RightArrow: return "→"
    case kVK_UpArrow: return "↑"
    case kVK_DownArrow: return "↓"
    case kVK_Home: return "↖"
    case kVK_End: return "↘"
    case kVK_PageUp: return "⇞"
    case kVK_PageDown: return "⇟"
    case kVK_F1: return "F1"
    case kVK_F2: return "F2"
    case kVK_F3: return "F3"
    case kVK_F4: return "F4"
    case kVK_F5: return "F5"
    case kVK_F6: return "F6"
    case kVK_F7: return "F7"
    case kVK_F8: return "F8"
    case kVK_F9: return "F9"
    case kVK_F10: return "F10"
    case kVK_F11: return "F11"
    case kVK_F12: return "F12"
    case kVK_F13: return "F13"
    case kVK_F14: return "F14"
    case kVK_F15: return "F15"
    case kVK_F16: return "F16"
    case kVK_F17: return "F17"
    case kVK_F18: return "F18"
    case kVK_F19: return "F19"
    case kVK_F20: return "F20"
    default: return "Key(\(keyCode))"
    }
}

public enum ButtonActionCategory: String, CaseIterable, Sendable {
    case general = "General"
    case navigation = "Navigation"
    case system = "Window & Spaces"
    case editing = "Editing"
    case browser = "Browser & Tabs"
    case media = "Media & Volume"
    case scroll = "Scrolling"
    case custom = "Custom"
}

public enum ButtonAction: Codable, Equatable, Hashable, Sendable {
    case passthrough
    case disabled
    case middleClick

    case back
    case forward

    case missionControl
    case appExpose
    case showDesktop
    case spaceLeft
    case spaceRight
    case launchpad
    case spotlight

    case copy
    case paste
    case cut
    case undo
    case redo

    case newTab
    case closeTab
    case reopenTab
    case refresh

    case zoomIn
    case zoomOut
    case zoomReset

    case playPause
    case nextTrack
    case previousTrack
    case volumeUp
    case volumeDown
    case volumeMute

    case dragToScroll

    case customShortcut(CustomShortcut)

    public var displayName: String {
        switch self {
        case .passthrough: return "Default (Passthrough)"
        case .disabled: return "Disabled (Do Nothing)"
        case .middleClick: return "Middle Click"
        case .back: return "Back (⌘[)"
        case .forward: return "Forward (⌘])"
        case .missionControl: return "Mission Control"
        case .appExpose: return "App Exposé"
        case .showDesktop: return "Show Desktop"
        case .spaceLeft: return "Move Left a Space"
        case .spaceRight: return "Move Right a Space"
        case .launchpad: return "Launchpad / Apps"
        case .spotlight: return "Spotlight Search"
        case .copy: return "Copy (⌘C)"
        case .paste: return "Paste (⌘V)"
        case .cut: return "Cut (⌘X)"
        case .undo: return "Undo (⌘Z)"
        case .redo: return "Redo (⇧⌘Z)"
        case .newTab: return "New Tab (⌘T)"
        case .closeTab: return "Close Tab (⌘W)"
        case .reopenTab: return "Reopen Closed Tab (⇧⌘T)"
        case .refresh: return "Reload / Refresh (⌘R)"
        case .zoomIn: return "Zoom In (⌘+)"
        case .zoomOut: return "Zoom Out (⌘-)"
        case .zoomReset: return "Actual Size (⌘0)"
        case .playPause: return "Play / Pause"
        case .nextTrack: return "Next Track"
        case .previousTrack: return "Previous Track"
        case .volumeUp: return "Volume Up"
        case .volumeDown: return "Volume Down"
        case .volumeMute: return "Mute / Unmute"
        case .dragToScroll: return "Drag to Scroll"
        case .customShortcut(let shortcut): return "Shortcut: \(shortcut.displayString)"
        }
    }

    public var category: ButtonActionCategory {
        switch self {
        case .passthrough, .disabled, .middleClick:
            return .general
        case .back, .forward:
            return .navigation
        case .missionControl, .appExpose, .showDesktop, .spaceLeft, .spaceRight, .launchpad, .spotlight:
            return .system
        case .copy, .paste, .cut, .undo, .redo:
            return .editing
        case .newTab, .closeTab, .reopenTab, .refresh, .zoomIn, .zoomOut, .zoomReset:
            return .browser
        case .playPause, .nextTrack, .previousTrack, .volumeUp, .volumeDown, .volumeMute:
            return .media
        case .dragToScroll:
            return .scroll
        case .customShortcut:
            return .custom
        }
    }

    public var systemImage: String {
        switch self {
        case .passthrough: return "arrow.uturn.right"
        case .disabled: return "nosign"
        case .middleClick: return "computermouse"
        case .back: return "chevron.left"
        case .forward: return "chevron.right"
        case .missionControl: return "rectangle.3.group"
        case .appExpose: return "square.grid.2x2"
        case .showDesktop: return "menubar.dock.rectangle"
        case .spaceLeft: return "arrow.left.square"
        case .spaceRight: return "arrow.right.square"
        case .launchpad: return "square.grid.3x3"
        case .spotlight: return "magnifyingglass"
        case .copy: return "doc.on.doc"
        case .paste: return "clipboard"
        case .cut: return "scissors"
        case .undo: return "arrow.uturn.backward"
        case .redo: return "arrow.uturn.forward"
        case .newTab: return "plus.square"
        case .closeTab: return "xmark.square"
        case .reopenTab: return "arrow.counterclockwise"
        case .refresh: return "arrow.clockwise"
        case .zoomIn: return "plus.magnifyingglass"
        case .zoomOut: return "minus.magnifyingglass"
        case .zoomReset: return "1.magnifyingglass"
        case .playPause: return "playpause"
        case .nextTrack: return "forward.end"
        case .previousTrack: return "backward.end"
        case .volumeUp: return "speaker.wave.3"
        case .volumeDown: return "speaker.wave.1"
        case .volumeMute: return "speaker.slash"
        case .dragToScroll: return "hand.draw"
        case .customShortcut: return "keyboard"
        }
    }

    public static var presets: [ButtonAction] {
        [
            .passthrough,
            .disabled,
            .middleClick,
            .dragToScroll,
            .back,
            .forward,
            .missionControl,
            .appExpose,
            .showDesktop,
            .spaceLeft,
            .spaceRight,
            .launchpad,
            .spotlight,
            .copy,
            .paste,
            .cut,
            .undo,
            .redo,
            .newTab,
            .closeTab,
            .reopenTab,
            .refresh,
            .zoomIn,
            .zoomOut,
            .zoomReset,
            .playPause,
            .nextTrack,
            .previousTrack,
            .volumeUp,
            .volumeDown,
            .volumeMute
        ]
    }
}

public enum MouseButtonID: Int, CaseIterable, Codable, Identifiable, Sendable {
    case middle = 2
    case sideBack = 3
    case sideForward = 4
    case extra1 = 5
    case extra2 = 6

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .middle: return "Middle Button (Wheel Click)"
        case .sideBack: return "Side Button 1 (Back)"
        case .sideForward: return "Side Button 2 (Forward)"
        case .extra1: return "Button 6"
        case .extra2: return "Button 7"
        }
    }

    public var shortLabel: String {
        switch self {
        case .middle: return "Middle"
        case .sideBack: return "Side 1"
        case .sideForward: return "Side 2"
        case .extra1: return "Btn 6"
        case .extra2: return "Btn 7"
        }
    }
}
