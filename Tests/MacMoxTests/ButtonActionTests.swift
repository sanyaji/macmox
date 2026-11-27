import Carbon
import CoreGraphics
import XCTest
@testable import MacMoxCore

final class ButtonActionTests: XCTestCase {
    func testCodableRoundTripWithCustomShortcut() throws {
        let shortcut = CustomShortcut(
            keyCode: UInt16(kVK_ANSI_K),
            flags: [.maskCommand, .maskShift]
        )
        XCTAssertEqual(shortcut.displayString, "⇧⌘K")

        let actions: [ButtonAction] = [
            .passthrough,
            .dragToScroll,
            .missionControl,
            .playPause,
            .customShortcut(shortcut)
        ]

        let data = try JSONEncoder().encode(actions)
        let decoded = try JSONDecoder().decode([ButtonAction].self, from: data)
        XCTAssertEqual(decoded, actions)
    }

    func testPresetsCoverAllNonCustomCategories() {
        XCTAssertFalse(ButtonAction.presets.isEmpty)
        XCTAssertTrue(ButtonAction.presets.contains(.dragToScroll))
        XCTAssertTrue(ButtonAction.presets.contains(.back))
        XCTAssertTrue(ButtonAction.presets.contains(.forward))
        XCTAssertTrue(ButtonAction.presets.contains(.missionControl))
        XCTAssertEqual(MouseButtonID.allCases.count, 5)
    }

    func testSymbolicHotKeyResolutionIncludesSecondaryFnForArrows() {
        let engine = SymbolicHotKeyEngine()
        let left = engine.resolve(.spaceLeft)
        let right = engine.resolve(.spaceRight)

        if left.keyCode == UInt16(kVK_LeftArrow) {
            XCTAssertTrue(
                CGEventFlags(rawValue: left.modifiers).contains(.maskSecondaryFn),
                "Space left arrow hotkey must include .maskSecondaryFn (0x800000)"
            )
        }
        if right.keyCode == UInt16(kVK_RightArrow) {
            XCTAssertTrue(
                CGEventFlags(rawValue: right.modifiers).contains(.maskSecondaryFn),
                "Space right arrow hotkey must include .maskSecondaryFn (0x800000)"
            )
        }
    }

    func testEnrichFlagsForKeyCode() {
        let leftFlags = enrichFlagsForKeyCode(UInt16(kVK_LeftArrow), flags: .maskControl)
        XCTAssertTrue(leftFlags.contains(.maskControl))
        XCTAssertTrue(leftFlags.contains(.maskSecondaryFn))

        let rightFlags = enrichFlagsForKeyCode(UInt16(kVK_RightArrow), flags: .maskControl)
        XCTAssertTrue(rightFlags.contains(.maskControl))
        XCTAssertTrue(rightFlags.contains(.maskSecondaryFn))

        let f11Flags = enrichFlagsForKeyCode(UInt16(kVK_F11), flags: [])
        XCTAssertTrue(f11Flags.contains(.maskSecondaryFn))

        let letterFlags = enrichFlagsForKeyCode(UInt16(kVK_ANSI_C), flags: .maskCommand)
        XCTAssertTrue(letterFlags.contains(.maskCommand))
        XCTAssertFalse(letterFlags.contains(.maskSecondaryFn))
    }
}
