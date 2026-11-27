import Foundation

public struct AppException: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var bundleIdentifier: String
    public var appName: String
    public var disableCompletely: Bool
    public var disableSmoothScroll: Bool
    public var disableReverseScroll: Bool
    public var disableButtonRemapping: Bool

    public init(
        id: UUID = UUID(),
        bundleIdentifier: String,
        appName: String,
        disableCompletely: Bool = false,
        disableSmoothScroll: Bool = false,
        disableReverseScroll: Bool = false,
        disableButtonRemapping: Bool = false
    ) {
        self.id = id
        self.bundleIdentifier = bundleIdentifier
        self.appName = appName
        self.disableCompletely = disableCompletely
        self.disableSmoothScroll = disableSmoothScroll
        self.disableReverseScroll = disableReverseScroll
        self.disableButtonRemapping = disableButtonRemapping
    }
}
