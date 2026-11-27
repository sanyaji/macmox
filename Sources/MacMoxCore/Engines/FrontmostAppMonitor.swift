import AppKit
import Foundation

public final class FrontmostAppMonitor: ObservableObject {
    @Published public private(set) var currentAppName: String
    @Published public private(set) var currentBundleID: String?

    private let lock = NSLock()
    private var snapshotBundleID: String?
    private var snapshotAppName: String

    private var observer: NSObjectProtocol?

    public init() {
        let front = NSWorkspace.shared.frontmostApplication
        let bundle = front?.bundleIdentifier
        let name = front?.localizedName ?? "Desktop"

        self.currentAppName = name
        self.currentBundleID = bundle
        self.snapshotBundleID = bundle
        self.snapshotAppName = name

        self.observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
                return
            }
            self?.update(app: app)
        }
    }

    public init(previewAppName: String, previewBundleID: String) {
        self.currentAppName = previewAppName
        self.currentBundleID = previewBundleID
        self.snapshotAppName = previewAppName
        self.snapshotBundleID = previewBundleID
    }

    deinit {
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    public func snapshot() -> (bundleID: String?, appName: String) {
        lock.lock()
        defer { lock.unlock() }
        return (snapshotBundleID, snapshotAppName)
    }

    private func update(app: NSRunningApplication) {
        let bundle = app.bundleIdentifier
        let name = app.localizedName ?? bundle ?? "Unknown"

        lock.lock()
        snapshotBundleID = bundle
        snapshotAppName = name
        lock.unlock()

        currentBundleID = bundle
        currentAppName = name
    }
}
