import AppKit
import ApplicationServices
import Foundation

public final class AccessibilityManager: ObservableObject {
    @Published public private(set) var isTrusted: Bool
    @Published public private(set) var isResetting = false

    public var onTrustGranted: (() -> Void)?

    private var timer: Timer?
    private var activeObserver: NSObjectProtocol?

    public var currentAppPath: String {
        Bundle.main.bundlePath
    }

    public init() {
        self.isTrusted = AXIsProcessTrusted()
        self.activeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            _ = self?.checkTrust()
        }
        if !self.isTrusted {
            startPolling()
        }
    }

    public init(previewTrusted: Bool) {
        self.isTrusted = previewTrusted
    }

    deinit {
        timer?.invalidate()
        if let activeObserver {
            NotificationCenter.default.removeObserver(activeObserver)
        }
    }

    @discardableResult
    public func checkTrust() -> Bool {
        let trusted = AXIsProcessTrusted()
        if trusted != isTrusted {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                let wasTrusted = self.isTrusted
                self.isTrusted = trusted
                if trusted && !wasTrusted {
                    self.stopPolling()
                    self.onTrustGranted?()
                } else if !trusted {
                    self.startPolling()
                }
            }
        } else if trusted {
            stopPolling()
        } else {
            startPolling()
        }
        return trusted
    }

    public func requestAccessPrompt() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isTrusted = trusted
            if trusted {
                self.stopPolling()
                self.onTrustGranted?()
            } else {
                self.startPolling()
            }
        }
    }

    public func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    public func revealAppInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    public func resetAndRequestAccess(completion: ((String?) -> Void)? = nil) {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.sanyaji.macmox"
        DispatchQueue.main.async { [weak self] in
            self?.isResetting = true
        }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            var errorMessage: String?
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
            process.arguments = ["reset", "Accessibility", bundleID]

            let errPipe = Pipe()
            process.standardError = errPipe

            do {
                try process.run()
                process.waitUntilExit()
                if process.terminationStatus != 0 {
                    let data = errPipe.fileHandleForReading.readDataToEndOfFile()
                    let msg = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    errorMessage = (msg?.isEmpty == false) ? msg : "tccutil exited with status \(process.terminationStatus)"
                }
            } catch {
                errorMessage = error.localizedDescription
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                guard let self else { return }
                self.isResetting = false
                self.requestAccessPrompt()
                self.openSystemSettings()
                completion?(errorMessage)
            }
        }
    }

    private func startPolling() {
        guard timer == nil else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.timer == nil else { return }
            self.timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                _ = self?.checkTrust()
            }
        }
    }

    private func stopPolling() {
        DispatchQueue.main.async { [weak self] in
            self?.timer?.invalidate()
            self?.timer = nil
        }
    }
}
