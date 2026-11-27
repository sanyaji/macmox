import AppKit
import Combine
import MacMoxCore

final class MenuBarController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let configStore: ConfigStore
    private let accessibility: AccessibilityManager
    private let frontmostAppMonitor: FrontmostAppMonitor
    private let hidDeviceMonitor: HIDDeviceMonitor
    private let pointerEngine: PointerEngine
    private let onOpenSettings: () -> Void
    private let onQuit: () -> Void

    private var cancellables = Set<AnyCancellable>()

    private let statusHeaderItem = NSMenuItem(title: "MacMox", action: nil, keyEquivalent: "")
    private let enableItem = NSMenuItem(title: "Enable MacMox", action: #selector(toggleEnabled), keyEquivalent: "")
    private let smoothScrollItem = NSMenuItem(title: "Smooth Scrolling", action: #selector(toggleSmoothScroll), keyEquivalent: "")
    private let reverseScrollItem = NSMenuItem(title: "Reverse Mouse Scroll", action: #selector(toggleReverseScroll), keyEquivalent: "")
    private let linearPointerItem = NSMenuItem(title: "Linear Pointer (No Acceleration)", action: #selector(toggleLinearPointer), keyEquivalent: "")
    private let toggleAppExceptionItem = NSMenuItem(title: "Disable for Active App", action: #selector(toggleActiveAppException), keyEquivalent: "")
    private let miceSubmenuItem = NSMenuItem(title: "Connected Mice", action: nil, keyEquivalent: "")
    private let accessibilityItem = NSMenuItem(title: "Reset & Grant Accessibility Permission…", action: #selector(openAccessibility), keyEquivalent: "")

    init(
        configStore: ConfigStore,
        accessibility: AccessibilityManager,
        frontmostAppMonitor: FrontmostAppMonitor,
        hidDeviceMonitor: HIDDeviceMonitor,
        pointerEngine: PointerEngine,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.configStore = configStore
        self.accessibility = accessibility
        self.frontmostAppMonitor = frontmostAppMonitor
        self.hidDeviceMonitor = hidDeviceMonitor
        self.pointerEngine = pointerEngine
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit
        super.init()

        setupMenu()
        observeChanges()
        refreshMenuState()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.delegate = self

        statusHeaderItem.isEnabled = false
        menu.addItem(statusHeaderItem)

        accessibilityItem.target = self
        menu.addItem(accessibilityItem)
        menu.addItem(.separator())

        for item in [enableItem, smoothScrollItem, reverseScrollItem, linearPointerItem] {
            item.target = self
            menu.addItem(item)
        }

        menu.addItem(.separator())
        toggleAppExceptionItem.target = self
        menu.addItem(toggleAppExceptionItem)

        let miceMenu = NSMenu()
        miceSubmenuItem.submenu = miceMenu
        menu.addItem(miceSubmenuItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "Quit MacMox", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func observeChanges() {
        configStore.$config
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshMenuState()
            }
            .store(in: &cancellables)

        accessibility.$isTrusted
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshMenuState()
            }
            .store(in: &cancellables)

        hidDeviceMonitor.$connectedMice
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshMenuState()
            }
            .store(in: &cancellables)
    }

    func menuWillOpen(_ menu: NSMenu) {
        _ = accessibility.checkTrust()
        hidDeviceMonitor.refresh()
        refreshMenuState()
    }

    func refreshMenuState() {
        let config = configStore.config
        let trusted = accessibility.isTrusted
        let active = config.general.isEnabled && trusted

        if let button = statusItem.button {
            let symbolName = active ? "computermouse.fill" : "computermouse"
            let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "MacMox")
            image?.isTemplate = true
            button.image = image
            button.appearsDisabled = !active
        }

        if !trusted {
            statusHeaderItem.title = "MacMox — Accessibility Required"
        } else if config.general.isEnabled {
            statusHeaderItem.title = "MacMox — Active"
        } else {
            statusHeaderItem.title = "MacMox — Paused"
        }

        accessibilityItem.isHidden = trusted

        enableItem.state = config.general.isEnabled ? .on : .off
        smoothScrollItem.state = config.scroll.smoothScrollEnabled ? .on : .off
        reverseScrollItem.state = config.scroll.reverseVertical ? .on : .off
        linearPointerItem.state = (config.pointer.manageSystemPointer && config.pointer.disableAcceleration) ? .on : .off

        let front = frontmostAppMonitor.snapshot()
        let bundleID = front.bundleID
        let ownBundleID = Bundle.main.bundleIdentifier
        if let bundleID, bundleID != ownBundleID {
            let isExcluded = config.exceptions.contains { $0.bundleIdentifier == bundleID && $0.disableCompletely }
            toggleAppExceptionItem.isHidden = false
            toggleAppExceptionItem.title = isExcluded
                ? "Re-enable for \(front.appName)"
                : "Disable for \(front.appName)"
            toggleAppExceptionItem.state = isExcluded ? .on : .off
        } else {
            toggleAppExceptionItem.isHidden = true
        }

        let mice = hidDeviceMonitor.connectedMice
        miceSubmenuItem.title = mice.isEmpty ? "Connected Mice (None)" : "Connected Mice (\(mice.count))"
        if let submenu = miceSubmenuItem.submenu {
            submenu.removeAllItems()
            if mice.isEmpty {
                let empty = NSMenuItem(title: "No External Mouse Detected", action: nil, keyEquivalent: "")
                empty.isEnabled = false
                submenu.addItem(empty)
            } else {
                for mouse in mice {
                    let item = NSMenuItem(
                        title: "\(mouse.name) (\(mouse.transport))",
                        action: nil,
                        keyEquivalent: ""
                    )
                    item.isEnabled = false
                    submenu.addItem(item)
                }
            }
        }
    }

    @objc private func toggleEnabled() {
        configStore.config.general.isEnabled.toggle()
    }

    @objc private func toggleSmoothScroll() {
        configStore.config.scroll.smoothScrollEnabled.toggle()
    }

    @objc private func toggleReverseScroll() {
        configStore.config.scroll.reverseVertical.toggle()
    }

    @objc private func toggleLinearPointer() {
        if configStore.config.pointer.manageSystemPointer && configStore.config.pointer.disableAcceleration {
            configStore.config.pointer.disableAcceleration = false
        } else {
            configStore.config.pointer.manageSystemPointer = true
            configStore.config.pointer.disableAcceleration = true
        }
        pointerEngine.apply(config: configStore.config.pointer, enabled: configStore.config.general.isEnabled)
    }

    @objc private func toggleActiveAppException() {
        let front = frontmostAppMonitor.snapshot()
        guard let bundleID = front.bundleID else { return }

        if let index = configStore.config.exceptions.firstIndex(where: { $0.bundleIdentifier == bundleID }) {
            if configStore.config.exceptions[index].disableCompletely {
                configStore.config.exceptions.remove(at: index)
            } else {
                configStore.config.exceptions[index].disableCompletely = true
            }
        } else {
            configStore.config.exceptions.append(
                AppException(
                    bundleIdentifier: bundleID,
                    appName: front.appName,
                    disableCompletely: true
                )
            )
        }
    }

    @objc private func openAccessibility() {
        accessibility.resetAndRequestAccess()
    }

    @objc private func openSettings() {
        onOpenSettings()
    }

    @objc private func quitApp() {
        onQuit()
    }
}
