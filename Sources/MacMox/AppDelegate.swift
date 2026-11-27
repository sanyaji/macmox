import AppKit
import MacMoxCore
import ServiceManagement
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let configStore = ConfigStore()
    let accessibility = AccessibilityManager()
    let frontmostAppMonitor = FrontmostAppMonitor()
    let hidDeviceMonitor = HIDDeviceMonitor()
    let eventMonitorBus = EventMonitorBus()
    let smoothScrollEngine = SmoothScrollEngine()
    let pointerEngine = PointerEngine()
    lazy var buttonRemapEngine = ButtonRemapEngine(smoothScrollEngine: smoothScrollEngine)
    lazy var eventTapEngine = EventTapEngine(
        config: configStore.config,
        frontmostAppMonitor: frontmostAppMonitor,
        smoothScrollEngine: smoothScrollEngine,
        buttonRemapEngine: buttonRemapEngine,
        monitorBus: eventMonitorBus
    )

    private var menuBarController: MenuBarController?
    private var settingsWindow: NSWindow?
    private var lastAppliedLaunchAtLogin: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configStore.onConfigChanged = { [weak self] newConfig in
            self?.handleConfigChanged(newConfig)
        }

        accessibility.onTrustGranted = { [weak self] in
            guard let self else { return }
            self.startOrStopEventTap()
            self.menuBarController?.refreshMenuState()
        }

        menuBarController = MenuBarController(
            configStore: configStore,
            accessibility: accessibility,
            frontmostAppMonitor: frontmostAppMonitor,
            hidDeviceMonitor: hidDeviceMonitor,
            pointerEngine: pointerEngine,
            onOpenSettings: { [weak self] in self?.showSettingsWindow() },
            onQuit: { NSApplication.shared.terminate(nil) }
        )

        lastAppliedLaunchAtLogin = configStore.config.general.launchAtLogin
        handleConfigChanged(configStore.config)
        startOrStopEventTap()

        if configStore.config.general.startMinimized {
            updateActivationPolicy(windowVisible: false)
        } else {
            showSettingsWindow()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            showSettingsWindow()
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        eventTapEngine.stop()
        smoothScrollEngine.reset()
        pointerEngine.restoreOriginalIfNeeded(config: configStore.config.pointer)
        configStore.saveNow()
    }

    func showSettingsWindow() {
        updateActivationPolicy(windowVisible: true)

        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }

        let rootView = MainSettingsView(
            configStore: configStore,
            accessibility: accessibility,
            pointerEngine: pointerEngine,
            hidDeviceMonitor: hidDeviceMonitor,
            frontmostAppMonitor: frontmostAppMonitor,
            eventMonitorBus: eventMonitorBus,
            launchAtLoginUpdater: { [weak self] enabled in
                self?.applyLaunchAtLogin(enabled) ?? (false, "App unavailable")
            }
        )

        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 880, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "MacMox"
        window.minSize = NSSize(width: 780, height: 540)
        window.contentViewController = hostingController
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self

        self.settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        updateActivationPolicy(windowVisible: false)
    }

    private func handleConfigChanged(_ config: AppConfig) {
        eventTapEngine.updateConfig(config)
        pointerEngine.apply(config: config.pointer, enabled: config.general.isEnabled)
        startOrStopEventTap()
        menuBarController?.refreshMenuState()

        if config.general.hideDockIconWhenClosed && !(settingsWindow?.isVisible ?? false) {
            updateActivationPolicy(windowVisible: false)
        } else if !config.general.hideDockIconWhenClosed {
            updateActivationPolicy(windowVisible: true)
        }

        if lastAppliedLaunchAtLogin != config.general.launchAtLogin {
            lastAppliedLaunchAtLogin = config.general.launchAtLogin
            _ = applyLaunchAtLogin(config.general.launchAtLogin)
        }
    }

    private func startOrStopEventTap() {
        if configStore.config.general.isEnabled && accessibility.checkTrust() {
            eventTapEngine.start()
        } else {
            eventTapEngine.stop()
            smoothScrollEngine.reset()
        }
    }

    private func updateActivationPolicy(windowVisible: Bool) {
        let hideDock = configStore.config.general.hideDockIconWhenClosed
        let target: NSApplication.ActivationPolicy = (!windowVisible && hideDock) ? .accessory : .regular
        if NSApplication.shared.activationPolicy() != target {
            NSApplication.shared.setActivationPolicy(target)
        }
    }

    @discardableResult
    private func applyLaunchAtLogin(_ enabled: Bool) -> (Bool, String?) {
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            return (false, "Launch at Login requires running from MacMox.app bundle.")
        }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return (true, nil)
        } catch {
            return (false, error.localizedDescription)
        }
    }
}
