import AppKit
import MacMoxCore
import SwiftUI

enum ScreenshotExporter {
    static func exportAll(to outputPath: String) {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        let outURL = URL(fileURLWithPath: outputPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: outURL, withIntermediateDirectories: true)

        let tempConfigURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("macmox-preview-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempConfigURL) }

        let configStore = ConfigStore(fileURL: tempConfigURL)
        configStore.config.general.isEnabled = true
        configStore.config.scroll.smoothScrollEnabled = true
        configStore.config.scroll.reverseVertical = true
        configStore.config.scroll.onlyDiscreteMouse = true
        configStore.config.scroll.stepPixels = 52
        configStore.config.scroll.durationSeconds = 0.28
        configStore.config.scroll.accelerationFactor = 1.6
        configStore.config.scroll.curve = .easeOutCubic

        configStore.config.pointer.manageSystemPointer = true
        configStore.config.pointer.disableAcceleration = true
        configStore.config.pointer.trackingSpeed = 0.875
        configStore.config.pointer.customSensitivityEnabled = true
        configStore.config.pointer.sensitivityMultiplier = 1.15

        configStore.config.setMapping(.dragToScroll, for: .middle)
        configStore.config.setMapping(.back, for: .sideBack)
        configStore.config.setMapping(.forward, for: .sideForward)
        configStore.config.setMapping(.missionControl, for: .extra1)
        configStore.config.setMapping(.spaceRight, for: .extra2)

        configStore.config.exceptions = [
            AppException(
                bundleIdentifier: "org.blenderfoundation.blender",
                appName: "Blender",
                disableCompletely: false,
                disableSmoothScroll: true,
                disableReverseScroll: true,
                disableButtonRemapping: true
            ),
            AppException(
                bundleIdentifier: "com.valvesoftware.cs2",
                appName: "Counter-Strike 2",
                disableCompletely: true
            ),
            AppException(
                bundleIdentifier: "com.adobe.Photoshop",
                appName: "Adobe Photoshop",
                disableCompletely: false,
                disableSmoothScroll: false,
                disableReverseScroll: true,
                disableButtonRemapping: false
            )
        ]

        let accessibility = AccessibilityManager(previewTrusted: true)
        let pointerEngine = PointerEngine(previewAcceleration: -1.0)
        let hidDeviceMonitor = HIDDeviceMonitor(previewMice: [
            ConnectedMouse(
                id: "preview-1",
                name: "MX Master 3S",
                manufacturer: "Logitech",
                vendorID: 0x046D,
                productID: 0xB034,
                transport: "Bluetooth Low Energy"
            )
        ])
        let frontmostAppMonitor = FrontmostAppMonitor(
            previewAppName: "Safari",
            previewBundleID: "com.apple.Safari"
        )
        let now = Date()
        let eventMonitorBus = EventMonitorBus(
            previewEvents: [
                MonitoredMouseEvent(
                    timestamp: now,
                    kind: "Scroll",
                    detail: "Ticks Y: 1.0, X: 0.0",
                    sourceDevice: "Mouse",
                    appName: "Safari",
                    actionTaken: "Smooth Scroll"
                ),
                MonitoredMouseEvent(
                    timestamp: now.addingTimeInterval(-0.24),
                    kind: "Button 3",
                    detail: "Side Button 1 (Back)",
                    sourceDevice: "Mouse",
                    appName: "Safari",
                    actionTaken: "Back (⌘[)",
                    buttonNumber: 3
                ),
                MonitoredMouseEvent(
                    timestamp: now.addingTimeInterval(-0.85),
                    kind: "Scroll",
                    detail: "ΔY: -12.4, ΔX: 0.0",
                    sourceDevice: "Trackpad / Continuous",
                    appName: "Xcode",
                    actionTaken: "Passthrough"
                ),
                MonitoredMouseEvent(
                    timestamp: now.addingTimeInterval(-1.42),
                    kind: "Button 4",
                    detail: "Side Button 2 (Forward)",
                    sourceDevice: "Mouse",
                    appName: "Finder",
                    actionTaken: "Forward (⌘])",
                    buttonNumber: 4
                ),
                MonitoredMouseEvent(
                    timestamp: now.addingTimeInterval(-2.10),
                    kind: "Button 5",
                    detail: "Button 6",
                    sourceDevice: "Mouse",
                    appName: "Finder",
                    actionTaken: "Mission Control",
                    buttonNumber: 5
                )
            ],
            detectedButton: .sideBack
        )

        let tabs: [(SettingsTab, String)] = [
            (.scrolling, "scrolling.png"),
            (.pointer, "pointer.png"),
            (.buttons, "buttons.png"),
            (.applications, "applications.png"),
            (.monitor, "monitor.png")
        ]

        for (tab, filename) in tabs {
            let rootView = MainSettingsView(
                configStore: configStore,
                accessibility: accessibility,
                pointerEngine: pointerEngine,
                hidDeviceMonitor: hidDeviceMonitor,
                frontmostAppMonitor: frontmostAppMonitor,
                eventMonitorBus: eventMonitorBus,
                launchAtLoginUpdater: { _ in (true, nil) },
                initialTab: tab
            )

            let hostingController = NSHostingController(rootView: rootView)
            let windowSize = NSSize(width: 860, height: 590)
            let window = NSWindow(
                contentRect: NSRect(origin: NSPoint(x: 40, y: 40), size: windowSize),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "MacMox"
            window.appearance = NSAppearance(named: .aqua)
            window.alphaValue = 0.0
            window.contentViewController = hostingController
            window.setContentSize(windowSize)
            window.orderFrontRegardless()

            let deadline = Date().addingTimeInterval(0.45)
            while Date() < deadline {
                RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.02))
            }

            if let contentView = window.contentView {
                contentView.layoutSubtreeIfNeeded()
                let bounds = contentView.bounds
                if let contentImage = captureView(contentView, bounds: bounds),
                   let framedData = frameShowcaseWindow(contentImage: contentImage, size: bounds.size, scale: 2) {
                    let dest = outURL.appendingPathComponent(filename)
                    try? framedData.write(to: dest, options: .atomic)
                }
            }

            window.orderOut(nil)
            window.close()
        }
    }

    private static func captureView(_ view: NSView, bounds: NSRect) -> CGImage? {
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else {
            return nil
        }
        rep.size = bounds.size
        view.cacheDisplay(in: bounds, to: rep)
        return rep.cgImage
    }

    private static func frameShowcaseWindow(contentImage: CGImage, size: NSSize, scale: Int) -> Data? {
        let titlebarH: CGFloat = 28
        let winW = size.width
        let winH = size.height + titlebarH
        let padX: CGFloat = 24
        let padTop: CGFloat = 18
        let padBottom: CGFloat = 30
        let totalW = winW + padX * 2
        let totalH = winH + padTop + padBottom

        let pxW = Int(totalW) * scale
        let pxH = Int(totalH) * scale

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pxW,
            pixelsHigh: pxH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }
        rep.size = NSSize(width: totalW, height: totalH)

        NSGraphicsContext.saveGraphicsState()
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = ctx
        let cg = ctx.cgContext

        let windowRect = CGRect(x: padX, y: padBottom, width: winW, height: winH)
        let cornerRadius: CGFloat = 12
        let windowPath = CGPath(roundedRect: windowRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

        cg.saveGState()
        cg.setShadow(
            offset: CGSize(width: 0, height: -8),
            blur: 18,
            color: NSColor.black.withAlphaComponent(0.22).cgColor
        )
        cg.addPath(windowPath)
        cg.setFillColor(NSColor.windowBackgroundColor.cgColor)
        cg.fillPath()
        cg.restoreGState()

        cg.saveGState()
        cg.addPath(windowPath)
        cg.clip()

        let contentRect = CGRect(x: windowRect.minX, y: windowRect.minY, width: winW, height: size.height)
        cg.interpolationQuality = .high
        cg.draw(contentImage, in: contentRect)

        let titleRect = CGRect(x: windowRect.minX, y: windowRect.maxY - titlebarH, width: winW, height: titlebarH)
        cg.setFillColor(NSColor(calibratedWhite: 0.96, alpha: 1.0).cgColor)
        cg.fill(titleRect)

        cg.setFillColor(NSColor.black.withAlphaComponent(0.08).cgColor)
        cg.fill(CGRect(x: titleRect.minX, y: titleRect.minY, width: winW, height: 1))

        let lightColors: [NSColor] = [
            NSColor(calibratedRed: 1.0, green: 0.37, blue: 0.34, alpha: 1.0),
            NSColor(calibratedRed: 1.0, green: 0.74, blue: 0.18, alpha: 1.0),
            NSColor(calibratedRed: 0.15, green: 0.79, blue: 0.25, alpha: 1.0)
        ]
        for (idx, color) in lightColors.enumerated() {
            let cx = titleRect.minX + 16 + CGFloat(idx) * 20
            let cy = titleRect.midY
            let dotRect = CGRect(x: cx - 5.5, y: cy - 5.5, width: 11, height: 11)
            cg.setFillColor(color.cgColor)
            cg.fillEllipse(in: dotRect)
        }

        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: NSColor(calibratedWhite: 0.22, alpha: 1.0)
        ]
        let titleStr = NSAttributedString(string: "MacMox", attributes: titleAttr)
        let titleSize = titleStr.size()
        titleStr.draw(at: NSPoint(
            x: titleRect.midX - titleSize.width / 2,
            y: titleRect.midY - titleSize.height / 2
        ))

        cg.restoreGState()

        cg.addPath(windowPath)
        cg.setStrokeColor(NSColor.black.withAlphaComponent(0.14).cgColor)
        cg.setLineWidth(1)
        cg.strokePath()

        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}
