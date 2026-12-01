#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates an Obsidian Black Glass macOS AppIcon.icns with monochrome glass ring + "OC" mark.
// Usage: swift scripts/generate_icon.swift [output_icns_path]

let outputPath = CommandLine.arguments.count > 1
  ? CommandLine.arguments[1]
  : "Resources/AppIcon.icns"

let fm = FileManager.default
let tmpRoot = fm.temporaryDirectory.appendingPathComponent("ocquota-icon-\(UUID().uuidString)")
let iconsetDir = tmpRoot.appendingPathComponent("AppIcon.iconset")
try fm.createDirectory(at: iconsetDir, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: tmpRoot) }

func renderIcon(pixelSize: Int) -> Data {
  let s = CGFloat(pixelSize)
  let colorSpace = CGColorSpaceCreateDeviceRGB()
  let ctx = CGContext(
    data: nil,
    width: pixelSize,
    height: pixelSize,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
  )!

  ctx.setAllowsAntialiasing(true)
  ctx.setShouldAntialias(true)

  // macOS Big Sur+ icon safe inset (~10% padding) and continuous squircle feel
  let pad = s * 0.095
  let iconRect = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
  let cornerRadius = iconRect.width * 0.225
  let bgPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

  // Outer drop shadow
  ctx.saveGState()
  ctx.setShadow(
    offset: CGSize(width: 0, height: -s * 0.018),
    blur: s * 0.045,
    color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.45)
  )
  ctx.addPath(bgPath)
  ctx.setFillColor(CGColor(red: 0.04, green: 0.045, blue: 0.055, alpha: 1.0))
  ctx.fillPath()
  ctx.restoreGState()

  // Clip to squircle for Obsidian Black Glass layers
  ctx.saveGState()
  ctx.addPath(bgPath)
  ctx.clip()

  // Deep obsidian vertical gradient
  let bgGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [
      CGColor(red: 0.13, green: 0.14, blue: 0.16, alpha: 1.0),
      CGColor(red: 0.04, green: 0.045, blue: 0.055, alpha: 1.0),
      CGColor(red: 0.015, green: 0.015, blue: 0.02, alpha: 1.0),
    ] as CFArray,
    locations: [0.0, 0.48, 1.0]
  )!
  ctx.drawLinearGradient(
    bgGrad,
    start: CGPoint(x: iconRect.midX, y: iconRect.maxY),
    end: CGPoint(x: iconRect.midX, y: iconRect.minY),
    options: []
  )

  // Subtle top specular sheen
  let sheenGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [
      CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.16),
      CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.0),
    ] as CFArray,
    locations: [0.0, 1.0]
  )!
  ctx.drawRadialGradient(
    sheenGrad,
    startCenter: CGPoint(x: iconRect.midX, y: iconRect.maxY * 0.92),
    startRadius: 0,
    endCenter: CGPoint(x: iconRect.midX, y: iconRect.maxY * 0.72),
    endRadius: iconRect.width * 0.65,
    options: []
  )

  // Monochrome progress ring
  let center = CGPoint(x: iconRect.midX, y: iconRect.midY)
  let ringRadius = iconRect.width * 0.34
  let ringWidth = iconRect.width * 0.072

  // Track circle
  ctx.setLineWidth(ringWidth)
  ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.13))
  ctx.addArc(center: center, radius: ringRadius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
  ctx.strokePath()

  // Active 78% arc (clockwise from top 12 o'clock) with subtle crisp glow
  ctx.saveGState()
  ctx.setShadow(
    offset: .zero,
    blur: s * 0.03,
    color: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.35)
  )
  ctx.setLineCap(.round)
  ctx.setLineWidth(ringWidth)
  ctx.setStrokeColor(CGColor(red: 0.96, green: 0.97, blue: 1.0, alpha: 0.95))
  let startAngle: CGFloat = .pi / 2.0
  let endAngle: CGFloat = startAngle - (.pi * 2.0 * 0.78)
  ctx.addArc(center: center, radius: ringRadius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
  ctx.strokePath()
  ctx.restoreGState()

  // Center "OC" mark using NSGraphicsContext so typography is sharp and centered
  let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = nsCtx
  let fontSize = iconRect.width * 0.275
  let font = NSFont.systemFont(ofSize: fontSize, weight: .bold)
  let roundedDescriptor = font.fontDescriptor.withDesign(.rounded) ?? font.fontDescriptor
  let roundedFont = NSFont(descriptor: roundedDescriptor, size: fontSize) ?? font
  let attrs: [NSAttributedString.Key: Any] = [
    .font: roundedFont,
    .foregroundColor: NSColor(calibratedWhite: 0.96, alpha: 0.96),
    .kern: -fontSize * 0.03,
  ]
  let str = NSAttributedString(string: "OC", attributes: attrs)
  let textSize = str.size()
  let textOrigin = CGPoint(
    x: center.x - textSize.width / 2.0,
    y: center.y - textSize.height / 2.0 - fontSize * 0.02
  )
  str.draw(at: textOrigin)
  NSGraphicsContext.restoreGraphicsState()

  ctx.restoreGState()

  // Crisp 1px-equivalent specular rim border
  ctx.addPath(bgPath)
  ctx.setLineWidth(max(1.0, s * 0.008))
  ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.22))
  ctx.strokePath()

  let cgImage = ctx.makeImage()!
  let rep = NSBitmapImageRep(cgImage: cgImage)
  return rep.representation(using: .png, properties: [:])!
}

let specs: [(String, Int)] = [
  ("icon_16x16.png", 16),
  ("icon_16x16@2x.png", 32),
  ("icon_32x32.png", 32),
  ("icon_32x32@2x.png", 64),
  ("icon_128x128.png", 128),
  ("icon_128x128@2x.png", 256),
  ("icon_256x256.png", 256),
  ("icon_256x256@2x.png", 512),
  ("icon_512x512.png", 512),
  ("icon_512x512@2x.png", 1024),
]

for (filename, px) in specs {
  let data = renderIcon(pixelSize: px)
  try data.write(to: iconsetDir.appendingPathComponent(filename))
}

let outURL = URL(fileURLWithPath: outputPath)
try fm.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconsetDir.path, "-o", outURL.path]
try proc.run()
proc.waitUntilExit()

guard proc.terminationStatus == 0 else {
  fputs("iconutil failed with status \(proc.terminationStatus)\n", stderr)
  exit(1)
}
print("Generated \(outURL.path)")
