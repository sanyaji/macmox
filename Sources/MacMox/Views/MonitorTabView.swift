import MacMoxCore
import SwiftUI

struct MonitorTabView: View {
    @ObservedObject var eventMonitorBus: EventMonitorBus
    @ObservedObject var frontmostAppMonitor: FrontmostAppMonitor

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Live Mouse Event Monitor")
                        .font(.headline)
                    Text("Active App: \(frontmostAppMonitor.currentAppName) (\(frontmostAppMonitor.currentBundleID ?? "unknown"))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Toggle("Pause", isOn: $eventMonitorBus.isPaused)
                    .toggleStyle(.button)

                Button("Clear") {
                    eventMonitorBus.clear()
                }
            }
            .padding(16)

            Divider()

            if eventMonitorBus.events.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 38))
                        .foregroundStyle(.secondary)
                    Text("Scroll or Press Mouse Buttons")
                        .font(.title3.weight(.medium))
                    Text("Events intercepted by MacMox appear here in real time with source device detection.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(eventMonitorBus.events) { item in
                            HStack(spacing: 10) {
                                Text(Self.timeFormatter.string(from: item.timestamp))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: 82, alignment: .leading)

                                Text(item.kind)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor.opacity(0.14))
                                    .cornerRadius(4)
                                    .frame(width: 78, alignment: .leading)

                                Text(item.detail)
                                    .font(.caption.monospaced())
                                    .lineLimit(1)

                                Spacer()

                                Text(item.sourceDevice)
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(item.sourceDevice == "Mouse" ? Color.blue.opacity(0.12) : Color.secondary.opacity(0.12))
                                    .cornerRadius(4)

                                Text(item.actionTaken)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 130, alignment: .trailing)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
                            )
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .navigationTitle("Monitor")
        .onAppear {
            eventMonitorBus.setMonitoring(true)
        }
        .onDisappear {
            eventMonitorBus.setMonitoring(false)
        }
    }
}
