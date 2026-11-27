import MacMoxCore
import SwiftUI

struct ScrollingTabView: View {
    @ObservedObject var configStore: ConfigStore

    var body: some View {
        Form {
            Section("Core Behavior (Mos-Style)") {
                Toggle("Enable Smooth Scrolling", isOn: $configStore.config.scroll.smoothScrollEnabled)
                Toggle("Reverse Vertical Mouse Scroll (Independent from Trackpad)", isOn: $configStore.config.scroll.reverseVertical)
                Toggle("Reverse Horizontal Mouse Scroll", isOn: $configStore.config.scroll.reverseHorizontal)
                Toggle("External Mouse Only (Leave Trackpad & Magic Mouse Native)", isOn: $configStore.config.scroll.onlyDiscreteMouse)
            }

            Section("Smoothness & Feel") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Step Distance")
                        Spacer()
                        Text("\(Int(configStore.config.scroll.stepPixels)) px")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $configStore.config.scroll.stepPixels, in: 10...150, step: 2)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Glide Duration")
                        Spacer()
                        Text(String(format: "%.2f s", configStore.config.scroll.durationSeconds))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $configStore.config.scroll.durationSeconds, in: 0.08...0.80, step: 0.02)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Rapid Scroll Acceleration")
                        Spacer()
                        Text(String(format: "%.1fx", configStore.config.scroll.accelerationFactor))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $configStore.config.scroll.accelerationFactor, in: 1.0...4.0, step: 0.1)
                }

                Picker("Easing Curve", selection: $configStore.config.scroll.curve) {
                    ForEach(ScrollCurve.allCases) { curve in
                        Text(curve.displayName).tag(curve)
                    }
                }

                ScrollCurvePreview(curve: configStore.config.scroll.curve)
                    .frame(height: 82)
            }

            Section("Modifier Keys") {
                Picker("Horizontal Scroll Modifier", selection: $configStore.config.scroll.horizontalModifier) {
                    ForEach(ModifierOption.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }

                Picker("Dash (Fast) Scroll Modifier", selection: $configStore.config.scroll.dashModifier) {
                    ForEach(ModifierOption.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }

                if configStore.config.scroll.dashModifier != .none {
                    HStack {
                        Text("Dash Multiplier")
                        Spacer()
                        Text(String(format: "%.1fx", configStore.config.scroll.dashMultiplier))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $configStore.config.scroll.dashMultiplier, in: 1.5...6.0, step: 0.5)
                }

                Picker("Bypass MacMox Modifier", selection: $configStore.config.scroll.bypassModifier) {
                    ForEach(ModifierOption.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }
            }

            Section("Live Scroll Test Area") {
                ScrollView([.vertical, .horizontal]) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(1...40, id: \.self) { row in
                            HStack(spacing: 12) {
                                Text("Row \(String(format: "%02d", row))")
                                    .font(.caption.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 58, alignment: .leading)
                                Text("Scroll vertically or hold \(configStore.config.scroll.horizontalModifier.displayName) to test horizontal smooth scrolling →")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer(minLength: 180)
                                Text("End")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                            .background(row.isMultiple(of: 2) ? Color.primary.opacity(0.03) : Color.clear)
                            .cornerRadius(4)
                        }
                    }
                    .padding(6)
                }
                .frame(height: 170)
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                )
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Scrolling")
    }
}

private struct ScrollCurvePreview: View {
    let curve: ScrollCurve

    var body: some View {
        Canvas { context, size in
            let pad: CGFloat = 10
            let w = size.width - pad * 2
            let h = size.height - pad * 2

            var grid = Path()
            grid.move(to: CGPoint(x: pad, y: pad + h))
            grid.addLine(to: CGPoint(x: pad + w, y: pad + h))
            grid.move(to: CGPoint(x: pad, y: pad))
            grid.addLine(to: CGPoint(x: pad, y: pad + h))
            context.stroke(grid, with: .color(.secondary.opacity(0.25)), lineWidth: 1)

            var path = Path()
            let steps = 60
            for i in 0...steps {
                let t = Double(i) / Double(steps)
                let yVal = curve.evaluate(t)
                let pt = CGPoint(
                    x: pad + CGFloat(t) * w,
                    y: pad + h - CGFloat(yVal) * h
                )
                if i == 0 {
                    path.move(to: pt)
                } else {
                    path.addLine(to: pt)
                }
            }
            context.stroke(path, with: .color(.accentColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
        .background(Color.primary.opacity(0.03))
        .cornerRadius(8)
    }
}
