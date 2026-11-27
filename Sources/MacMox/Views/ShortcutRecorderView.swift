import AppKit
import MacMoxCore
import SwiftUI

struct ShortcutRecorderSheet: View {
    let buttonName: String
    let initialShortcut: CustomShortcut?
    let onSave: (CustomShortcut) -> Void
    let onCancel: () -> Void

    @State private var recorded: CustomShortcut?

    var body: some View {
        VStack(spacing: 16) {
            Text("Record Shortcut for \(buttonName)")
                .font(.headline)

            Text("Press any key combination (e.g. ⌘⇧K or F5)")
                .font(.caption)
                .foregroundStyle(.secondary)

            ZStack {
                ShortcutKeyCaptureView { newShortcut in
                    recorded = newShortcut
                }
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.accentColor.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.accentColor.opacity(0.5), lineWidth: 1.5)
                    )

                Text(recorded?.displayString ?? initialShortcut?.displayString ?? "Waiting for key press…")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle((recorded ?? initialShortcut) == nil ? .secondary : .primary)
            }
            .frame(height: 64)

            HStack {
                Button("Cancel") {
                    onCancel()
                }
                Spacer()
                Button("Save Shortcut") {
                    if let shortcut = recorded ?? initialShortcut {
                        onSave(shortcut)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled((recorded ?? initialShortcut) == nil)
            }
        }
        .padding(20)
        .frame(width: 360)
    }
}

private struct ShortcutKeyCaptureView: NSViewRepresentable {
    let onCapture: (CustomShortcut) -> Void

    func makeNSView(context: Context) -> KeyCaptureNSView {
        let view = KeyCaptureNSView()
        view.onCapture = onCapture
        DispatchQueue.main.async {
            view.window?.makeFirstResponder(view)
        }
        return view
    }

    func updateNSView(_ nsView: KeyCaptureNSView, context: Context) {
        nsView.onCapture = onCapture
    }
}

private final class KeyCaptureNSView: NSView {
    var onCapture: ((CustomShortcut) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        var flags = CGEventFlags()
        if event.modifierFlags.contains(.command) { flags.insert(.maskCommand) }
        if event.modifierFlags.contains(.shift) { flags.insert(.maskShift) }
        if event.modifierFlags.contains(.option) { flags.insert(.maskAlternate) }
        if event.modifierFlags.contains(.control) { flags.insert(.maskControl) }

        let shortcut = CustomShortcut(keyCode: event.keyCode, flags: flags)
        onCapture?(shortcut)
    }
}
