#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Renders a crisp 1920x1080 Obsidian Black Glass showcase cover for OCQuota.
// Usage: swift scripts/generate_preview.swift [output_jpg_path]

let outputPath = CommandLine.arguments.count > 1
  ? CommandLine.arguments[1]
  : "Resources/preview.jpg"

let W = 1920
let H = 1080
let fw = CGFloat(W)
let fh = CGFloat(H)

let colorSpace = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(
  data: nil,
  width: W,
  height: H,
  bitsPerComponent: 8,
  bytesPerRow: 0,
  space: colorSpace,
  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!

ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.setShouldSmoothFonts(true)

// Helper: flip to top-left origin for effortless UI layout
func drawInFlipped(_ block: () -> Void) {
  ctx.saveGState()
  ctx.translateBy(x: 0, y: fh)
  ctx.scaleBy(x: 1, y: -1)
  let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: true)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = nsCtx
  block()
  NSGraphicsContext.restoreGraphicsState()
  ctx.restoreGState()
}

func roundedFont(_ size: CGFloat, weight: NSFont.Weight = .regular, monoDigits: Bool = false) -> NSFont {
  let base: NSFont = monoDigits
    ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
    : NSFont.systemFont(ofSize: size, weight: weight)
  if !monoDigits, let desc = base.fontDescriptor.withDesign(.rounded), let f = NSFont(descriptor: desc, size: size) {
    return f
  }
  return base
}

func drawText(_ string: String, at point: CGPoint, font: NSFont, color: NSColor) {
  let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
  NSAttributedString(string: string, attributes: attrs).draw(at: point)
}

func measureText(_ string: String, font: NSFont) -> CGSize {
  NSAttributedString(string: string, attributes: [.font: font]).size()
}

func fillRoundedRect(_ rect: CGRect, radius: CGFloat, color: NSColor) {
  let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
  color.setFill()
  path.fill()
}

func strokeRoundedRect(_ rect: CGRect, radius: CGFloat, color: NSColor, width: CGFloat = 1.5) {
  let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
  path.lineWidth = width
  color.setStroke()
  path.stroke()
}

// 1. Deep Obsidian Studio Background
let bgGrad = CGGradient(
  colorsSpace: colorSpace,
  colors: [
    CGColor(red: 0.045, green: 0.052, blue: 0.072, alpha: 1.0),
    CGColor(red: 0.020, green: 0.022, blue: 0.030, alpha: 1.0),
    CGColor(red: 0.010, green: 0.011, blue: 0.015, alpha: 1.0),
  ] as CFArray,
  locations: [0.0, 0.52, 1.0]
)!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: fh), end: CGPoint(x: fw, y: 0), options: [])

// Subtle ambient studio spotlight behind the UI card
let glowGrad = CGGradient(
  colorsSpace: colorSpace,
  colors: [
    CGColor(red: 0.25, green: 0.30, blue: 0.42, alpha: 0.24),
    CGColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 0.08),
    CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0),
  ] as CFArray,
  locations: [0.0, 0.48, 1.0]
)!
ctx.drawRadialGradient(
  glowGrad,
  startCenter: CGPoint(x: fw * 0.62, y: fh * 0.56),
  startRadius: 20,
  endCenter: CGPoint(x: fw * 0.62, y: fh * 0.56),
  endRadius: 680,
  options: []
)

drawInFlipped {
  // 2. Top macOS Menu Bar
  let barH: CGFloat = 56
  NSColor(calibratedWhite: 0.06, alpha: 0.88).setFill()
  NSBezierPath(rect: CGRect(x: 0, y: 0, width: fw, height: barH)).fill()
  NSColor(calibratedWhite: 1.0, alpha: 0.08).setFill()
  NSBezierPath(rect: CGRect(x: 0, y: barH - 1, width: fw, height: 1)).fill()

  // Left menu bar items
  drawText("", at: CGPoint(x: 34, y: 12), font: NSFont.systemFont(ofSize: 26, weight: .regular), color: NSColor(calibratedWhite: 0.92, alpha: 0.9))
  drawText("OCQuota", at: CGPoint(x: 84, y: 16), font: NSFont.systemFont(ofSize: 20, weight: .semibold), color: NSColor(calibratedWhite: 0.92, alpha: 0.9))

  // Right menu bar items: Mini Ring + "82%" centered above the dropdown panel
  let panelCenterX: CGFloat = fw * 0.635
  let ringCenter = CGPoint(x: panelCenterX - 38, y: barH / 2)
  let ringR: CGFloat = 11
  let track = NSBezierPath()
  track.appendArc(withCenter: ringCenter, radius: ringR, startAngle: 0, endAngle: 360)
  track.lineWidth = 3.2
  NSColor(calibratedWhite: 1.0, alpha: 0.22).setStroke()
  track.stroke()

  let arc = NSBezierPath()
  arc.appendArc(withCenter: ringCenter, radius: ringR, startAngle: -90, endAngle: -90 + 360 * 0.82, clockwise: false)
  arc.lineWidth = 3.2
  arc.lineCapStyle = .round
  NSColor(calibratedWhite: 0.98, alpha: 0.96).setStroke()
  arc.stroke()

  drawText("82%", at: CGPoint(x: panelCenterX - 16, y: 15), font: roundedFont(21, weight: .semibold, monoDigits: true), color: NSColor(calibratedWhite: 0.98, alpha: 0.96))

  // 3. Left Hero Copy (clean editorial title + feature pills)
  let leftX: CGFloat = 112
  // App badge pill
  let badgeRect = CGRect(x: leftX, y: 236, width: 224, height: 42)
  fillRoundedRect(badgeRect, radius: 21, color: NSColor(calibratedWhite: 1.0, alpha: 0.08))
  strokeRoundedRect(badgeRect, radius: 21, color: NSColor(calibratedWhite: 1.0, alpha: 0.16), width: 1.2)
  drawText("macOS 14+ · Swift 6", at: CGPoint(x: leftX + 22, y: 245), font: roundedFont(18, weight: .semibold), color: NSColor(calibratedWhite: 0.88, alpha: 0.92))

  drawText("OCQuota", at: CGPoint(x: leftX, y: 306), font: roundedFont(92, weight: .bold), color: NSColor(calibratedWhite: 0.98, alpha: 1.0))
  drawText("OpenCode Quota Monitor", at: CGPoint(x: leftX, y: 420), font: roundedFont(34, weight: .medium), color: NSColor(calibratedWhite: 0.72, alpha: 1.0))

  let subtitle = "ติดตาม Context Token, Burn Rate, เวลารีเซ็ต\nและโควต้า Multi-Provider แบบเรียลไทม์บน Menu Bar"
  let para = NSMutableParagraphStyle()
  para.lineSpacing = 10
  NSAttributedString(
    string: subtitle,
    attributes: [
      .font: NSFont.systemFont(ofSize: 24, weight: .regular),
      .foregroundColor: NSColor(calibratedWhite: 0.56, alpha: 1.0),
      .paragraphStyle: para,
    ]
  ).draw(at: CGPoint(x: leftX, y: 486))

  // Feature chips
  let chips = ["SSE Realtime", "Burn Rate", "Obsidian Glass", "⌥⇧O Hotkey"]
  var cx = leftX
  for chip in chips {
    let f = roundedFont(17, weight: .medium)
    let sz = measureText(chip, font: f)
    let r = CGRect(x: cx, y: 616, width: sz.width + 32, height: 40)
    fillRoundedRect(r, radius: 20, color: NSColor(calibratedWhite: 1.0, alpha: 0.06))
    strokeRoundedRect(r, radius: 20, color: NSColor(calibratedWhite: 1.0, alpha: 0.14), width: 1.0)
    drawText(chip, at: CGPoint(x: cx + 16, y: 625), font: f, color: NSColor(calibratedWhite: 0.86, alpha: 0.92))
    cx += r.width + 12
  }

  // 4. Right Showcase: DropNotchShape Obsidian Black Glass Panel emerging from Menu Bar
  let panelW: CGFloat = 760
  let panelH: CGFloat = 530
  let ear: CGFloat = 26
  let bot: CGFloat = 42
  let panelX = panelCenterX - panelW / 2
  let panelY = barH - 1

  let notchPath = NSBezierPath()
  notchPath.move(to: CGPoint(x: panelX, y: panelY))
  notchPath.curve(
    to: CGPoint(x: panelX + ear, y: panelY + ear),
    controlPoint1: CGPoint(x: panelX + ear, y: panelY),
    controlPoint2: CGPoint(x: panelX + ear, y: panelY)
  )
  notchPath.line(to: CGPoint(x: panelX + ear, y: panelY + panelH - bot))
  notchPath.curve(
    to: CGPoint(x: panelX + ear + bot, y: panelY + panelH),
    controlPoint1: CGPoint(x: panelX + ear, y: panelY + panelH),
    controlPoint2: CGPoint(x: panelX + ear, y: panelY + panelH)
  )
  notchPath.line(to: CGPoint(x: panelX + panelW - ear - bot, y: panelY + panelH))
  notchPath.curve(
    to: CGPoint(x: panelX + panelW - ear, y: panelY + panelH - bot),
    controlPoint1: CGPoint(x: panelX + panelW - ear, y: panelY + panelH),
    controlPoint2: CGPoint(x: panelX + panelW - ear, y: panelY + panelH)
  )
  notchPath.line(to: CGPoint(x: panelX + panelW - ear, y: panelY + ear))
  notchPath.curve(
    to: CGPoint(x: panelX + panelW, y: panelY),
    controlPoint1: CGPoint(x: panelX + panelW - ear, y: panelY),
    controlPoint2: CGPoint(x: panelX + panelW - ear, y: panelY)
  )
  notchPath.close()

  // Shadow + obsidian fill
  ctx.saveGState()
  let shadow = NSShadow()
  shadow.shadowColor = NSColor(calibratedWhite: 0.0, alpha: 0.72)
  shadow.shadowBlurRadius = 48
  shadow.shadowOffset = NSSize(width: 0, height: -20)
  shadow.set()
  NSColor(calibratedRed: 0.025, green: 0.027, blue: 0.033, alpha: 0.97).setFill()
  notchPath.fill()
  ctx.restoreGState()

  // Crisp glass rim
  notchPath.lineWidth = 1.6
  NSColor(calibratedWhite: 1.0, alpha: 0.16).setStroke()
  notchPath.stroke()

  // Inside Panel Layout
  let ix = panelX + ear + 34
  let iw = panelW - (ear + 34) * 2
  var iy = panelY + 34

  // Header Row
  drawText("OCQuota", at: CGPoint(x: ix, y: iy), font: roundedFont(28, weight: .bold), color: .white)
  let statusRect = CGRect(x: ix + 136, y: iy + 3, width: 102, height: 30)
  fillRoundedRect(statusRect, radius: 15, color: NSColor(calibratedWhite: 1.0, alpha: 0.09))
  strokeRoundedRect(statusRect, radius: 15, color: NSColor(calibratedWhite: 1.0, alpha: 0.16), width: 1.0)
  fillRoundedRect(CGRect(x: statusRect.minX + 12, y: statusRect.midY - 4.5, width: 9, height: 9), radius: 4.5, color: NSColor(calibratedWhite: 0.92, alpha: 0.95))
  drawText("Live", at: CGPoint(x: statusRect.minX + 29, y: statusRect.minY + 4), font: roundedFont(16, weight: .semibold), color: NSColor(calibratedWhite: 0.90, alpha: 0.95))

  drawText("• 17:06:12", at: CGPoint(x: ix + iw - 190, y: iy + 7), font: roundedFont(17, weight: .medium, monoDigits: true), color: NSColor(calibratedWhite: 0.62, alpha: 1.0))
  fillRoundedRect(CGRect(x: ix + iw - 84, y: iy + 1, width: 36, height: 36), radius: 18, color: NSColor(calibratedWhite: 1.0, alpha: 0.10))
  fillRoundedRect(CGRect(x: ix + iw - 38, y: iy + 1, width: 36, height: 36), radius: 18, color: NSColor(calibratedWhite: 1.0, alpha: 0.10))
  drawText("⤢", at: CGPoint(x: ix + iw - 74, y: iy + 6), font: NSFont.systemFont(ofSize: 18, weight: .medium), color: NSColor(calibratedWhite: 0.85, alpha: 1.0))
  drawText("⚙", at: CGPoint(x: ix + iw - 28, y: iy + 5), font: NSFont.systemFont(ofSize: 19, weight: .medium), color: NSColor(calibratedWhite: 0.85, alpha: 1.0))

  iy += 58

  // Main Glass Context Card
  let cardRect = CGRect(x: ix, y: iy, width: iw, height: 244)
  fillRoundedRect(cardRect, radius: 24, color: NSColor(calibratedWhite: 1.0, alpha: 0.055))
  strokeRoundedRect(cardRect, radius: 24, color: NSColor(calibratedWhite: 1.0, alpha: 0.13), width: 1.2)

  let cxIn = cardRect.minX + 24
  let cwIn = cardRect.width - 48
  var cyIn = cardRect.minY + 20

  drawText("OCQuota — Release v3.3", at: CGPoint(x: cxIn, y: cyIn), font: NSFont.systemFont(ofSize: 18, weight: .semibold), color: NSColor(calibratedWhite: 0.94, alpha: 1.0))
  let modelStr = "Claude Sonnet · opencode"
  let modelF = NSFont.systemFont(ofSize: 16, weight: .medium)
  let modelW = measureText(modelStr, font: modelF).width
  drawText(modelStr, at: CGPoint(x: cxIn + cwIn - modelW, y: cyIn + 2), font: modelF, color: NSColor(calibratedWhite: 0.58, alpha: 1.0))

  cyIn += 42
  drawText("856,320", at: CGPoint(x: cxIn, y: cyIn), font: roundedFont(52, weight: .bold, monoDigits: true), color: .white)
  drawText("tokens left", at: CGPoint(x: cxIn + 234, y: cyIn + 26), font: NSFont.systemFont(ofSize: 19, weight: .medium), color: NSColor(calibratedWhite: 0.56, alpha: 1.0))
  let pctStr = "82%"
  let pctF = roundedFont(38, weight: .bold, monoDigits: true)
  let pctW = measureText(pctStr, font: pctF).width
  drawText(pctStr, at: CGPoint(x: cxIn + cwIn - pctW, y: cyIn + 10), font: pctF, color: .white)

  cyIn += 78
  // Progress Bar
  let barRect = CGRect(x: cxIn, y: cyIn, width: cwIn, height: 11)
  fillRoundedRect(barRect, radius: 5.5, color: NSColor(calibratedWhite: 1.0, alpha: 0.12))
  fillRoundedRect(CGRect(x: cxIn, y: cyIn, width: cwIn * 0.18, height: 11), radius: 5.5, color: NSColor(calibratedWhite: 0.96, alpha: 0.95))

  cyIn += 28
  drawText("Used 192k / 1.0M   ·   ~44 turns left   ·   Cache Hit 91%", at: CGPoint(x: cxIn, y: cyIn + 4), font: roundedFont(16, weight: .medium, monoDigits: true), color: NSColor(calibratedWhite: 0.65, alpha: 1.0))
  let compRect = CGRect(x: cxIn + cwIn - 110, y: cyIn - 2, width: 110, height: 32)
  fillRoundedRect(compRect, radius: 9, color: NSColor(calibratedWhite: 1.0, alpha: 0.10))
  strokeRoundedRect(compRect, radius: 9, color: NSColor(calibratedWhite: 1.0, alpha: 0.18), width: 1.0)
  drawText("/compact", at: CGPoint(x: compRect.minX + 18, y: compRect.minY + 5), font: roundedFont(16, weight: .semibold), color: NSColor(calibratedWhite: 0.92, alpha: 1.0))

  iy += cardRect.height + 24

  // Summary row
  drawText("OpenRouter 100%   ·   Today 19.4M tokens   ·   ⚡ 2.1s · 54 t/s", at: CGPoint(x: ix + 6, y: iy), font: roundedFont(17, weight: .medium, monoDigits: true), color: NSColor(calibratedWhite: 0.64, alpha: 1.0))

  iy += 44
  NSColor(calibratedWhite: 1.0, alpha: 0.12).setFill()
  NSBezierPath(rect: CGRect(x: ix, y: iy, width: iw, height: 1)).fill()

  iy += 20
  // Footer pills
  let footerPills = ["↻ Refresh", "Guides ▾", "Consoles ▾"]
  var fx = ix
  for label in footerPills {
    let f = roundedFont(17, weight: .medium)
    let sz = measureText(label, font: f)
    let r = CGRect(x: fx, y: iy, width: sz.width + 32, height: 40)
    fillRoundedRect(r, radius: 20, color: NSColor(calibratedWhite: 1.0, alpha: 0.08))
    strokeRoundedRect(r, radius: 20, color: NSColor(calibratedWhite: 1.0, alpha: 0.14), width: 1.0)
    drawText(label, at: CGPoint(x: fx + 16, y: iy + 9), font: f, color: NSColor(calibratedWhite: 0.92, alpha: 0.95))
    fx += r.width + 12
  }
  drawText("Restart   Quit", at: CGPoint(x: ix + iw - 124, y: iy + 9), font: roundedFont(17, weight: .medium), color: NSColor(calibratedWhite: 0.56, alpha: 1.0))
}

let cgImage = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: cgImage)
let jpegData = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!
let outURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try jpegData.write(to: outURL)
print("Generated \(outURL.path) (\(jpegData.count / 1024) KB)")
