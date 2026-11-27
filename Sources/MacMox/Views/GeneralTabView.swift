import AppKit
import MacMoxCore
import SwiftUI
import UniformTypeIdentifiers

struct GeneralTabView: View {
    @ObservedObject var configStore: ConfigStore
    @ObservedObject var accessibility: AccessibilityManager
    @ObservedObject var hidDeviceMonitor: HIDDeviceMonitor
    let launchAtLoginUpdater: (Bool) -> (Bool, String?)

    @State private var statusMessage: String?
    @State private var showResetAlert = false

    var body: some View {
        Form {
            Section("Engine & Permissions") {
                Toggle("Enable MacMox Mouse Engine", isOn: $configStore.config.general.isEnabled)

                HStack {
                    Label(
                        accessibility.isTrusted ? "Accessibility Access Granted" : "Accessibility Access Not Granted",
                        systemImage: accessibility.isTrusted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(accessibility.isTrusted ? .green : .orange)
                    Spacer()
                    if !accessibility.isTrusted {
                        Button(accessibility.isResetting ? "Resetting…" : "Reset & Re-grant") {
                            accessibility.resetAndRequestAccess()
                        }
                        .disabled(accessibility.isResetting)
                        Button("Reveal App") {
                            accessibility.revealAppInFinder()
                        }
                        Button("Open System Settings") {
                            accessibility.requestAccessPrompt()
                            accessibility.openSystemSettings()
                        }
                    }
                    Button("Check") {
                        _ = accessibility.checkTrust()
                    }
                }

                Text("Running App: \(accessibility.currentAppPath)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            Section("Startup & Window") {
                Toggle("Launch MacMox at Login", isOn: Binding(
                    get: { configStore.config.general.launchAtLogin },
                    set: { newValue in
                        configStore.config.general.launchAtLogin = newValue
                        let result = launchAtLoginUpdater(newValue)
                        if !result.0, let msg = result.1 {
                            statusMessage = msg
                        } else {
                            statusMessage = nil
                        }
                    }
                ))

                Toggle("Hide Dock Icon When Window Is Closed", isOn: $configStore.config.general.hideDockIconWhenClosed)
                Toggle("Start Minimized in Menu Bar", isOn: $configStore.config.general.startMinimized)

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Section {
                if hidDeviceMonitor.connectedMice.isEmpty {
                    HStack {
                        Image(systemName: "computermouse")
                            .foregroundStyle(.secondary)
                        Text("No external HID mice detected (built-in trackpads remain untouched).")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(hidDeviceMonitor.connectedMice) { mouse in
                        HStack(spacing: 12) {
                            Image(systemName: "computermouse.fill")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(mouse.name)
                                    .font(.body.weight(.medium))
                                Text("\(mouse.manufacturer) • \(mouse.transport) • \(mouse.vendorProductLabel)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("Connected")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.green.opacity(0.15))
                                .foregroundStyle(.green)
                                .clipShape(Capsule())
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Connected Mice")
                    Spacer()
                    Button("Refresh") {
                        hidDeviceMonitor.refresh()
                    }
                    .buttonStyle(.link)
                }
            }

            Section("Configuration Backup") {
                HStack(spacing: 12) {
                    Button("Export Config…") {
                        exportConfig()
                    }
                    Button("Import Config…") {
                        importConfig()
                    }
                    Spacer()
                    Button("Reset All Defaults", role: .destructive) {
                        showResetAlert = true
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("General")
        .alert("Reset All Settings?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                configStore.resetToDefaults()
            }
        } message: {
            Text("This restores all scrolling, pointer, button mappings, and app exceptions to default values.")
        }
    }

    private func exportConfig() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "macmox-config.json"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try configStore.exportJSON()
                try data.write(to: url, options: .atomic)
                statusMessage = "Exported configuration to \(url.lastPathComponent)."
            } catch {
                statusMessage = "Export failed: \(error.localizedDescription)"
            }
        }
    }

    private func importConfig() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                try configStore.importJSON(data)
                statusMessage = "Imported configuration from \(url.lastPathComponent)."
            } catch {
                statusMessage = "Import failed: \(error.localizedDescription)"
            }
        }
    }
}
