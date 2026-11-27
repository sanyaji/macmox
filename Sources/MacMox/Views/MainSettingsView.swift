import MacMoxCore
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general = "General"
    case scrolling = "Scrolling"
    case pointer = "Pointer"
    case buttons = "Buttons"
    case applications = "Applications"
    case monitor = "Monitor"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .general: return "gearshape"
        case .scrolling: return "scroll"
        case .pointer: return "cursorarrow.motionlines"
        case .buttons: return "computermouse"
        case .applications: return "app.badge"
        case .monitor: return "waveform.path.ecg"
        }
    }
}

struct MainSettingsView: View {
    @ObservedObject var configStore: ConfigStore
    @ObservedObject var accessibility: AccessibilityManager
    @ObservedObject var pointerEngine: PointerEngine
    @ObservedObject var hidDeviceMonitor: HIDDeviceMonitor
    @ObservedObject var frontmostAppMonitor: FrontmostAppMonitor
    @ObservedObject var eventMonitorBus: EventMonitorBus
    let launchAtLoginUpdater: (Bool) -> (Bool, String?)

    @State private var selectedTab: SettingsTab

    init(
        configStore: ConfigStore,
        accessibility: AccessibilityManager,
        pointerEngine: PointerEngine,
        hidDeviceMonitor: HIDDeviceMonitor,
        frontmostAppMonitor: FrontmostAppMonitor,
        eventMonitorBus: EventMonitorBus,
        launchAtLoginUpdater: @escaping (Bool) -> (Bool, String?),
        initialTab: SettingsTab = .scrolling
    ) {
        self.configStore = configStore
        self.accessibility = accessibility
        self.pointerEngine = pointerEngine
        self.hidDeviceMonitor = hidDeviceMonitor
        self.frontmostAppMonitor = frontmostAppMonitor
        self.eventMonitorBus = eventMonitorBus
        self.launchAtLoginUpdater = launchAtLoginUpdater
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 3) {
                        ForEach(SettingsTab.allCases) { tab in
                            Button {
                                selectedTab = tab
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: tab.systemImage)
                                        .frame(width: 18)
                                        .foregroundStyle(selectedTab == tab ? .white : Color.accentColor)
                                    Text(tab.rawValue)
                                        .font(.body)
                                        .foregroundStyle(selectedTab == tab ? .white : .primary)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(selectedTab == tab ? Color.accentColor : Color.clear)
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                }

                Divider()

                statusFooter
                    .padding(12)
            }
            .navigationSplitViewColumnWidth(min: 185, ideal: 205, max: 230)
        } detail: {
            VStack(spacing: 0) {
                if !accessibility.isTrusted {
                    accessibilityBanner
                }

                detailView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 780, minHeight: 540)
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedTab {
        case .general:
            GeneralTabView(
                configStore: configStore,
                accessibility: accessibility,
                hidDeviceMonitor: hidDeviceMonitor,
                launchAtLoginUpdater: launchAtLoginUpdater
            )
        case .scrolling:
            ScrollingTabView(configStore: configStore)
        case .pointer:
            PointerTabView(configStore: configStore, pointerEngine: pointerEngine)
        case .buttons:
            ButtonsTabView(configStore: configStore, eventMonitorBus: eventMonitorBus)
        case .applications:
            ApplicationsTabView(configStore: configStore, frontmostAppMonitor: frontmostAppMonitor)
        case .monitor:
            MonitorTabView(
                eventMonitorBus: eventMonitorBus,
                frontmostAppMonitor: frontmostAppMonitor
            )
        }
    }

    private var statusFooter: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 1) {
                Text(statusTitle)
                    .font(.caption.weight(.semibold))
                Text(statusSubtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private var statusColor: Color {
        if !accessibility.isTrusted { return .orange }
        return configStore.config.general.isEnabled ? .green : .secondary
    }

    private var statusTitle: String {
        if !accessibility.isTrusted { return "Needs Permission" }
        return configStore.config.general.isEnabled ? "MacMox Active" : "Paused"
    }

    private var statusSubtitle: String {
        let count = hidDeviceMonitor.connectedMice.count
        return count == 1 ? "1 mouse detected" : "\(count) mice detected"
    }

    private var accessibilityBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.shield.fill")
                .font(.title3)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Accessibility Permission Required")
                    .font(.headline)
                Text("After an update, toggling the switch off/on does not refresh permission — use Reset & Re-grant.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(accessibility.currentAppPath)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            Button(accessibility.isResetting ? "Resetting…" : "Reset & Re-grant") {
                accessibility.resetAndRequestAccess()
            }
            .buttonStyle(.borderedProminent)
            .disabled(accessibility.isResetting)
            Button("Grant Access") {
                accessibility.requestAccessPrompt()
                accessibility.openSystemSettings()
            }
            Button("Recheck") {
                _ = accessibility.checkTrust()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.12))
    }
}
