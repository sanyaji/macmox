import AppKit
import MacMoxCore
import SwiftUI
import UniformTypeIdentifiers

struct ApplicationsTabView: View {
    @ObservedObject var configStore: ConfigStore
    @ObservedObject var frontmostAppMonitor: FrontmostAppMonitor

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Per-Application Exceptions")
                        .font(.headline)
                    Text("Disable smooth scrolling, reverse scrolling, or button remapping for specific apps such as games or CAD tools.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()

                Menu("Add Running App") {
                    let runningApps = NSWorkspace.shared.runningApplications
                        .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil }
                        .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }

                    ForEach(runningApps, id: \.processIdentifier) { app in
                        if let bundleID = app.bundleIdentifier {
                            Button(app.localizedName ?? bundleID) {
                                addException(bundleID: bundleID, name: app.localizedName ?? bundleID)
                            }
                        }
                    }
                }

                Button("Choose App…") {
                    pickApplication()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(16)

            Divider()

            if configStore.config.exceptions.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    Image(systemName: "app.dashed")
                        .font(.system(size: 38))
                        .foregroundStyle(.secondary)
                    Text("No Application Exceptions")
                        .font(.title3.weight(.medium))
                    Text("All MacMox scroll and button rules currently apply to every application.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                Form {
                    Section("Excluded Applications") {
                        ForEach($configStore.config.exceptions) { $exception in
                            HStack(spacing: 12) {
                                appIcon(for: exception.bundleIdentifier)
                                    .resizable()
                                    .frame(width: 28, height: 28)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exception.appName)
                                        .font(.body.weight(.medium))
                                    Text(exception.bundleIdentifier)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(minWidth: 150, alignment: .leading)

                                Spacer()

                                Toggle("Disable All", isOn: $exception.disableCompletely)
                                    .toggleStyle(.checkbox)
                                    .fixedSize()
                                Toggle("No Smooth", isOn: $exception.disableSmoothScroll)
                                    .toggleStyle(.checkbox)
                                    .fixedSize()
                                    .disabled(exception.disableCompletely)
                                Toggle("No Reverse", isOn: $exception.disableReverseScroll)
                                    .toggleStyle(.checkbox)
                                    .fixedSize()
                                    .disabled(exception.disableCompletely)
                                Toggle("No Remap", isOn: $exception.disableButtonRemapping)
                                    .toggleStyle(.checkbox)
                                    .fixedSize()
                                    .disabled(exception.disableCompletely)

                                Button(role: .destructive) {
                                    configStore.config.exceptions.removeAll { $0.id == exception.id }
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .formStyle(.grouped)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .navigationTitle("Applications")
    }

    private func pickApplication() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            let bundle = Bundle(url: url)
            let bundleID = bundle?.bundleIdentifier ?? url.deletingPathExtension().lastPathComponent
            let name = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                ?? url.deletingPathExtension().lastPathComponent
            addException(bundleID: bundleID, name: name)
        }
    }

    private func addException(bundleID: String, name: String) {
        guard !configStore.config.exceptions.contains(where: { $0.bundleIdentifier == bundleID }) else {
            return
        }
        configStore.config.exceptions.append(
            AppException(
                bundleIdentifier: bundleID,
                appName: name,
                disableCompletely: true
            )
        )
    }

    private func appIcon(for bundleID: String) -> Image {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
        }
        return Image(systemName: "app")
    }
}
