import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: swift generate-icon.swift <output.icns>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]

func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = context

    let cg = context.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)

    // macOS squircle inset
    let inset = s * 0.08
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cornerRadius = rect.width * 0.225
    let squircle = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    cg.saveGState()
    cg.addPath(squircle)
    cg.clip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let colors = [
        NSColor(calibratedRed: 0.14, green: 0.19, blue: 0.36, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.24, green: 0.35, blue: 0.78, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.12, green: 0.65, blue: 0.85, alpha: 1.0).cgColor
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 0.55, 1.0]) {
        cg.drawLinearGradient(
            gradient,
            start: CGPoint(x: rect.minX, y: rect.minY),
            end: CGPoint(x: rect.maxX, y: rect.maxY),
            options: []
        )
    }
    cg.restoreGState()

    // Subtle inner highlight border
    cg.saveGState()
    cg.addPath(squircle)
    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.24).cgColor)
    cg.setLineWidth(max(1.0, s * 0.015))
    cg.strokePath()
    cg.restoreGState()

    // Stylized mouse silhouette
    let mouseW = s * 0.38
    let mouseH = s * 0.54
    let mouseRect = CGRect(
        x: (s - mouseW) / 2.0,
        y: (s - mouseH) / 2.0 - s * 0.02,
        width: mouseW,
        height: mouseH
    )
    let mousePath = CGPath(
        roundedRect: mouseRect,
        cornerWidth: mouseW * 0.48,
        cornerHeight: mouseW * 0.48,
        transform: nil
    )

    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -s * 0.02), blur: s * 0.05, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    cg.addPath(mousePath)
    cg.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
    cg.fillPath()
    cg.restoreGState()

    // Scroll wheel pill
    let wheelW = mouseW * 0.16
    let wheelH = mouseH * 0.20
    let wheelRect = CGRect(
        x: (s - wheelW) / 2.0,
        y: mouseRect.maxY - mouseH * 0.34,
        width: wheelW,
        height: wheelH
    )
    let wheelPath = CGPath(
        roundedRect: wheelRect,
        cornerWidth: wheelW / 2.0,
        cornerHeight: wheelW / 2.0,
        transform: nil
    )
    cg.addPath(wheelPath)
    cg.setFillColor(NSColor(calibratedRed: 0.20, green: 0.38, blue: 0.82, alpha: 1.0).cgColor)
    cg.fillPath()

    // Smooth wave accent at bottom of mouse
    let wave = CGMutablePath()
    let waveY = mouseRect.minY + mouseH * 0.24
    wave.move(to: CGPoint(x: mouseRect.minX + mouseW * 0.22, y: waveY))
    wave.addCurve(
        to: CGPoint(x: mouseRect.maxX - mouseW * 0.22, y: waveY),
        control1: CGPoint(x: mouseRect.midX - mouseW * 0.10, y: waveY + mouseH * 0.08),
        control2: CGPoint(x: mouseRect.midX + mouseW * 0.10, y: waveY - mouseH * 0.08)
    )
    cg.addPath(wave)
    cg.setStrokeColor(NSColor(calibratedRed: 0.14, green: 0.62, blue: 0.84, alpha: 0.9).cgColor)
    cg.setLineWidth(max(1.5, s * 0.028))
    cg.setLineCap(.round)
    cg.strokePath()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let chunkSpecs: [(String, Int)] = [
    ("icp4", 16),
    ("ic11", 32),
    ("icp5", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

func appendBigEndian(_ data: inout Data, _ value: UInt32) {
    var be = value.bigEndian
    withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
}

var body = Data()
for (typeCode, px) in chunkSpecs {
    guard let png = renderIcon(size: px) else { continue }
    let typeBytes = Array(typeCode.utf8)
    guard typeBytes.count == 4 else { continue }
    body.append(contentsOf: typeBytes)
    appendBigEndian(&body, UInt32(8 + png.count))
    body.append(png)
}

var icnsData = Data("icns".utf8)
appendBigEndian(&icnsData, UInt32(8 + body.count))
icnsData.append(body)

let outURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try icnsData.write(to: outURL, options: .atomic)
