import MacMoxCore
import SwiftUI

struct PointerTabView: View {
    @ObservedObject var configStore: ConfigStore
    @ObservedObject var pointerEngine: PointerEngine

    var body: some View {
        Form {
            Section("System Pointer & Acceleration (SteerMouse-Style)") {
                Toggle("Manage System Mouse Pointer", isOn: $configStore.config.pointer.manageSystemPointer)

                Toggle("Disable Pointer Acceleration (Linear 1:1 Mode)", isOn: $configStore.config.pointer.disableAcceleration)
                    .disabled(!configStore.config.pointer.manageSystemPointer)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Mouse Tracking Speed")
                        Spacer()
                        Text(String(format: "%.2f", configStore.config.pointer.trackingSpeed))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $configStore.config.pointer.trackingSpeed, in: 0.0...5.0, step: 0.0625)
                        .disabled(!configStore.config.pointer.manageSystemPointer || configStore.config.pointer.disableAcceleration)
                }

                HStack {
                    Text("Current macOS HID Mouse Acceleration")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let current = pointerEngine.currentSystemAcceleration {
                        Text(current < 0 ? "Linear (-1.0)" : String(format: "%.4f", current))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Unavailable")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Fine Sensitivity Multiplier (Event Tap)") {
                Toggle("Enable Software Sensitivity Multiplier", isOn: $configStore.config.pointer.customSensitivityEnabled)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Sensitivity Multiplier")
                        Spacer()
                        Text(String(format: "%.2fx", configStore.config.pointer.sensitivityMultiplier))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $configStore.config.pointer.sensitivityMultiplier, in: 0.25...4.0, step: 0.05)
                        .disabled(!configStore.config.pointer.customSensitivityEnabled)
                }

                Text("Multiplies raw mouse cursor delta with subpixel preservation — useful for high-DPI gaming mice or slowing down overly fast sensors.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Safety & Restore") {
                Toggle("Restore Original macOS Pointer Settings on Quit", isOn: $configStore.config.pointer.restoreSystemOnQuit)

                HStack {
                    Button("Restore macOS Pointer Now") {
                        configStore.config.pointer.manageSystemPointer = false
                        _ = pointerEngine.restoreSystemDefaultNow()
                    }
                    Spacer()
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Pointer")
        .onAppear {
            pointerEngine.refreshSystemAcceleration()
        }
    }
}
