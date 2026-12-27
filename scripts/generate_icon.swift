#!/usr/bin/env swift

import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_icon.swift <output-icns-path>\n", stderr)
    exit(1)
}

let outputIcnsPath = CommandLine.arguments[1]

func renderIcon(pixelSize: Int) -> Data? {
    let size = CGFloat(pixelSize)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        return nil
    }

    NSGraphicsContext.saveGraphicsState()
    guard let context = NSGraphicsContext(bitmapImageRep: rep) else {
        NSGraphicsContext.restoreGraphicsState()
        return nil
    }
    NSGraphicsContext.current = context

    let cg = context.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)

    let inset = size * 0.075
    let cardRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let cornerRadius = cardRect.width * 0.225
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)

    cg.saveGState()
    cardPath.addClip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let colors = [
        NSColor(calibratedRed: 0.08, green: 0.14, blue: 0.15, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.12, green: 0.27, blue: 0.24, alpha: 1.0).cgColor
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
        cg.drawLinearGradient(
            gradient,
            start: CGPoint(x: cardRect.midX, y: cardRect.minY),
            end: CGPoint(x: cardRect.midX, y: cardRect.maxY),
            options: []
        )
    }
    cg.restoreGState()

    // Subtle inner border
    NSColor(calibratedWhite: 1.0, alpha: 0.16).setStroke()
    cardPath.lineWidth = max(1.0, size * 0.014)
    cardPath.stroke()

    // Draw centered mole emblem
    let s = cardRect.width / 100.0
    let ox = cardRect.minX
    let oy = cardRect.minY

    func pt(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
        NSPoint(x: ox + x * s, y: oy + y * s)
    }

    NSColor(calibratedRed: 0.88, green: 0.98, blue: 0.93, alpha: 1.0).setStroke()
    NSColor(calibratedRed: 0.88, green: 0.98, blue: 0.93, alpha: 1.0).setFill()

    let head = NSBezierPath()
    head.move(to: pt(20, 26))
    head.curve(to: pt(50, 79), controlPoint1: pt(20, 58), controlPoint2: pt(32, 79))
    head.curve(to: pt(80, 26), controlPoint1: pt(68, 79), controlPoint2: pt(80, 58))
    head.line(to: pt(70, 20))
    head.curve(to: pt(30, 20), controlPoint1: pt(60, 15), controlPoint2: pt(40, 15))
    head.close()
    head.lineWidth = max(1.5, 5.2 * s)
    head.lineJoinStyle = .round
    head.stroke()

    // Accent emerald nose
    NSColor(calibratedRed: 0.34, green: 0.86, blue: 0.62, alpha: 1.0).setFill()
    let nose = NSBezierPath(ovalIn: NSRect(
        x: ox + 41.5 * s,
        y: oy + 29 * s,
        width: 17 * s,
        height: 12 * s
    ))
    nose.fill()

    // Eyes
    NSColor(calibratedRed: 0.92, green: 0.99, blue: 0.95, alpha: 1.0).setFill()
    NSBezierPath(ovalIn: NSRect(x: ox + 34 * s, y: oy + 51 * s, width: 7.5 * s, height: 7.5 * s)).fill()
    NSBezierPath(ovalIn: NSRect(x: ox + 58.5 * s, y: oy + 51 * s, width: 7.5 * s, height: 7.5 * s)).fill()

    // Whiskers
    NSColor(calibratedRed: 0.88, green: 0.98, blue: 0.93, alpha: 0.85).setStroke()
    let whiskers = NSBezierPath()
    whiskers.move(to: pt(31, 38)); whiskers.line(to: pt(13, 42))
    whiskers.move(to: pt(31, 31)); whiskers.line(to: pt(14, 29))
    whiskers.move(to: pt(69, 38)); whiskers.line(to: pt(87, 42))
    whiskers.move(to: pt(69, 31)); whiskers.line(to: pt(86, 29))
    whiskers.lineWidth = max(1.0, 4.2 * s)
    whiskers.lineCapStyle = .round
    whiskers.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

func appendUInt32BE(_ value: UInt32, to data: inout Data) {
    var bigEndian = value.bigEndian
    withUnsafeBytes(of: &bigEndian) { bytes in
        data.append(contentsOf: bytes)
    }
}

let iconSlots: [(String, Int)] = [
    ("icp4", 16),
    ("ic11", 32),
    ("icp5", 32),
    ("ic12", 64),
    ("icp6", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var renderedBySize: [Int: Data] = [:]
var chunksData = Data()

for (chunkType, px) in iconSlots {
    let pngData: Data
    if let cached = renderedBySize[px] {
        pngData = cached
    } else {
        guard let generated = renderIcon(pixelSize: px) else {
            fputs("Failed to render \(px)x\(px) icon\n", stderr)
            exit(1)
        }
        renderedBySize[px] = generated
        pngData = generated
    }

    guard let typeBytes = chunkType.data(using: .ascii), typeBytes.count == 4 else {
        fputs("Invalid ICNS chunk type: \(chunkType)\n", stderr)
        exit(1)
    }

    chunksData.append(typeBytes)
    appendUInt32BE(UInt32(8 + pngData.count), to: &chunksData)
    chunksData.append(pngData)
}

var icnsData = Data()
icnsData.append("icns".data(using: .ascii)!)
appendUInt32BE(UInt32(8 + chunksData.count), to: &icnsData)
icnsData.append(chunksData)

let outputURL = URL(fileURLWithPath: outputIcnsPath)
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try icnsData.write(to: outputURL, options: .atomic)
