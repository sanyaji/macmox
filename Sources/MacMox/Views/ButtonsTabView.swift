import MacMoxCore
import SwiftUI

struct ButtonsTabView: View {
    @ObservedObject var configStore: ConfigStore
    @ObservedObject var eventMonitorBus: EventMonitorBus

    @State private var selectedButton: MouseButtonID = .sideBack
    @State private var recordingButton: MouseButtonID?

    private var hasDragToScroll: Bool {
        MouseButtonID.allCases.contains { configStore.config.mapping(for: $0) == .dragToScroll }
    }

    var body: some View {
        Form {
            Section("Interactive Mouse Diagram") {
                HStack(spacing: 20) {
                    MouseDiagramView(
                        selectedButton: $selectedButton,
                        lastDetectedButton: eventMonitorBus.lastDetectedButton
                    )
                    .frame(width: 170, height: 220)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Press any extra mouse button (Middle, Side 1/2, Button 6/7) to highlight it automatically, or click a hotspot on the diagram.")
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        if let detected = eventMonitorBus.lastDetectedButton {
                            HStack(spacing: 6) {
                                Image(systemName: "dot.radiowaves.left.and.right")
                                    .foregroundStyle(.green)
                                Text("Detected: \(detected.displayName)")
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.green.opacity(0.12))
                            .cornerRadius(8)
                        }

                        Divider()

                        Text("Selected: \(selectedButton.displayName)")
                            .font(.headline)

                        actionPicker(for: selectedButton)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("All Button Mappings") {
                ForEach(MouseButtonID.allCases) { button in
                    HStack(spacing: 12) {
                        Image(systemName: configStore.config.mapping(for: button).systemImage)
                            .frame(width: 20)
                            .foregroundStyle(button == selectedButton ? Color.accentColor : Color.secondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(button.displayName)
                                .font(.body.weight(button == selectedButton ? .semibold : .regular))
                            Text("HID Button #\(button.rawValue)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        actionPicker(for: button)
                            .frame(width: 240)

                        Button("Shortcut…") {
                            recordingButton = button
                        }
                        .buttonStyle(.bordered)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedButton = button
                    }
                }
            }

            if hasDragToScroll {
                Section("Drag-to-Scroll Settings") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Drag Scroll Sensitivity")
                            Spacer()
                            Text(String(format: "%.1fx", configStore.config.scroll.dragToScrollSpeed))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $configStore.config.scroll.dragToScrollSpeed, in: 0.5...5.0, step: 0.25)
                    }
                    Toggle("Reverse Drag-to-Scroll Direction", isOn: $configStore.config.scroll.dragToScrollReverse)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Buttons")
        .onAppear {
            eventMonitorBus.setButtonDetection(true)
        }
        .onDisappear {
            eventMonitorBus.setButtonDetection(false)
        }
        .onChange(of: eventMonitorBus.lastDetectedButton) { newValue in
            if let newValue {
                selectedButton = newValue
            }
        }
        .sheet(item: $recordingButton) { button in
            ShortcutRecorderSheet(
                buttonName: button.displayName,
                initialShortcut: {
                    if case .customShortcut(let s) = configStore.config.mapping(for: button) {
                        return s
                    }
                    return nil
                }(),
                onSave: { shortcut in
                    configStore.config.setMapping(.customShortcut(shortcut), for: button)
                    recordingButton = nil
                },
                onCancel: {
                    recordingButton = nil
                }
            )
        }
    }

    private func actionPicker(for button: MouseButtonID) -> some View {
        let current = configStore.config.mapping(for: button)
        let selectionBinding = Binding<ButtonAction>(
            get: { configStore.config.mapping(for: button) },
            set: { configStore.config.setMapping($0, for: button) }
        )

        return Picker("", selection: selectionBinding) {
            if case .customShortcut = current {
                Text(current.displayName).tag(current)
                Divider()
            }
            ForEach(ButtonActionCategory.allCases, id: \.self) { category in
                let items = ButtonAction.presets.filter { $0.category == category }
                if !items.isEmpty {
                    Section(category.rawValue) {
                        ForEach(items, id: \.self) { action in
                            Text(action.displayName).tag(action)
                        }
                    }
                }
            }
        }
        .labelsHidden()
    }
}

private struct MouseDiagramView: View {
    @Binding var selectedButton: MouseButtonID
    let lastDetectedButton: MouseButtonID?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 56, style: .continuous)
                .fill(Color.secondary.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 56, style: .continuous)
                        .stroke(Color.secondary.opacity(0.35), lineWidth: 2)
                )
                .frame(width: 112, height: 190)

            // Left & right split lines
            Path { path in
                path.move(to: CGPoint(x: 85, y: 16))
                path.addLine(to: CGPoint(x: 85, y: 86))
                path.move(to: CGPoint(x: 29, y: 86))
                path.addLine(to: CGPoint(x: 141, y: 86))
            }
            .stroke(Color.secondary.opacity(0.25), lineWidth: 1.2)

            hotspot(.middle, label: "M", width: 20, height: 38, x: 85, y: 52)
            hotspot(.sideForward, label: "S2", width: 16, height: 34, x: 24, y: 86)
            hotspot(.sideBack, label: "S1", width: 16, height: 34, x: 24, y: 126)
            hotspot(.extra1, label: "6", width: 22, height: 20, x: 85, y: 108)
            hotspot(.extra2, label: "7", width: 22, height: 20, x: 85, y: 134)
        }
    }

    private func hotspot(
        _ button: MouseButtonID,
        label: String,
        width: CGFloat,
        height: CGFloat,
        x: CGFloat,
        y: CGFloat
    ) -> some View {
        let isSelected = selectedButton == button
        let isDetected = lastDetectedButton == button

        return Button {
            selectedButton = button
        } label: {
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.accentColor : (isDetected ? Color.green.opacity(0.6) : Color.secondary.opacity(0.28)))
                .frame(width: width, height: height)
                .overlay(
                    Text(label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(isSelected ? .white : .primary)
                )
        }
        .buttonStyle(.plain)
        .position(x: x, y: y)
    }
}
