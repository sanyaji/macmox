import XCTest
@testable import MacMoxCore

final class ConfigStoreTests: XCTestCase {
    func testSaveLoadAndExportImportRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("macmox-test-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let configURL = tempDir.appendingPathComponent("config.json")
        let store = ConfigStore(fileURL: configURL)
        store.config.scroll.stepPixels = 92
        store.config.scroll.reverseVertical = false
        store.config.pointer.disableAcceleration = true
        store.config.setMapping(.missionControl, for: .sideBack)
        store.config.exceptions.append(
            AppException(
                bundleIdentifier: "com.example.game",
                appName: "Game",
                disableCompletely: true
            )
        )
        store.saveNow()

        let reloaded = ConfigStore(fileURL: configURL)
        XCTAssertEqual(reloaded.config.scroll.stepPixels, 92)
        XCTAssertFalse(reloaded.config.scroll.reverseVertical)
        XCTAssertTrue(reloaded.config.pointer.disableAcceleration)
        XCTAssertEqual(reloaded.config.mapping(for: .sideBack), .missionControl)
        XCTAssertEqual(reloaded.config.exceptions.count, 1)

        let exported = try reloaded.exportJSON()
        reloaded.resetToDefaults()
        XCTAssertEqual(reloaded.config.scroll.stepPixels, 48)
        try reloaded.importJSON(exported)
        XCTAssertEqual(reloaded.config.scroll.stepPixels, 92)
    }

    func testEffectiveBehaviorPerAppException() {
        var config = AppConfig()
        config.exceptions = [
            AppException(
                bundleIdentifier: "com.apple.Safari",
                appName: "Safari",
                disableCompletely: false,
                disableSmoothScroll: true,
                disableReverseScroll: false,
                disableButtonRemapping: true
            ),
            AppException(
                bundleIdentifier: "com.valve.steam",
                appName: "Steam",
                disableCompletely: true
            )
        ]

        let normal = config.effectiveBehavior(for: "com.apple.Finder")
        XCTAssertTrue(normal.isEnabled)
        XCTAssertTrue(normal.allowSmoothScroll)
        XCTAssertTrue(normal.allowReverseScroll)
        XCTAssertTrue(normal.allowButtonRemapping)

        let safari = config.effectiveBehavior(for: "com.apple.Safari")
        XCTAssertTrue(safari.isEnabled)
        XCTAssertFalse(safari.allowSmoothScroll)
        XCTAssertTrue(safari.allowReverseScroll)
        XCTAssertFalse(safari.allowButtonRemapping)

        let steam = config.effectiveBehavior(for: "com.valve.steam")
        XCTAssertFalse(steam.isEnabled)

        config.general.isEnabled = false
        XCTAssertFalse(config.effectiveBehavior(for: "com.apple.Finder").isEnabled)
    }
}
