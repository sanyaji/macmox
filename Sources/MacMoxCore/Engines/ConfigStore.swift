import Combine
import Foundation

public final class ConfigStore: ObservableObject {
    @Published public var config: AppConfig {
        didSet {
            guard !isLoading else { return }
            onConfigChanged?(config)
            scheduleSave()
        }
    }

    public var onConfigChanged: ((AppConfig) -> Void)?

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var saveWorkItem: DispatchWorkItem?
    private let ioQueue = DispatchQueue(label: "com.sanyaji.macmox.configstore", qos: .utility)
    private var isLoading = false

    public static var defaultConfigURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return appSupport
            .appendingPathComponent("MacMox", isDirectory: true)
            .appendingPathComponent("config.json")
    }

    public init(fileURL: URL = ConfigStore.defaultConfigURL) {
        self.fileURL = fileURL
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = encoder
        self.decoder = JSONDecoder()

        if let data = try? Data(contentsOf: fileURL),
           let loaded = try? decoder.decode(AppConfig.self, from: data) {
            self.config = loaded
        } else {
            self.config = AppConfig()
        }
    }

    public func saveNow() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        let snapshot = config
        let targetURL = fileURL
        ioQueue.sync {
            writeConfig(snapshot, to: targetURL)
        }
    }

    public func resetToDefaults() {
        config = AppConfig()
        saveNow()
    }

    public func exportJSON() throws -> Data {
        try encoder.encode(config)
    }

    public func importJSON(_ data: Data) throws {
        let decoded = try decoder.decode(AppConfig.self, from: data)
        isLoading = true
        config = decoded
        isLoading = false
        onConfigChanged?(decoded)
        saveNow()
    }

    private func scheduleSave() {
        saveWorkItem?.cancel()
        let snapshot = config
        let targetURL = fileURL
        let item = DispatchWorkItem { [weak self] in
            self?.writeConfig(snapshot, to: targetURL)
        }
        saveWorkItem = item
        ioQueue.asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    private func writeConfig(_ snapshot: AppConfig, to url: URL) {
        do {
            let folder = url.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try encoder.encode(snapshot)
            try data.write(to: url, options: .atomic)
        } catch {
            NSLog("MacMox ConfigStore failed to save config: \(error.localizedDescription)")
        }
    }
}
