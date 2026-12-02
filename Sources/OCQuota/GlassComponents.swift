import AppKit
import SwiftUI

// MARK: - Bouncy Tactile Button Style (boring.notch feel)

struct BouncyButtonStyle: ButtonStyle {
  var pressedScale: CGFloat = 0.88

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
      .opacity(configuration.isPressed ? 0.78 : 1.0)
      .animation(.spring(response: 0.22, dampingFraction: 0.60), value: configuration.isPressed)
  }
}

// MARK: - Translucent Glass Backdrop

struct GlassBackground: NSViewRepresentable {
  let material: NSVisualEffectView.Material

  init(material: NSVisualEffectView.Material = .hudWindow) {
    self.material = material
  }

  func makeNSView(context: Context) -> NSVisualEffectView {
    let view = NSVisualEffectView()
    view.material = material
    view.blendingMode = .behindWindow
    view.state = .active
    view.wantsLayer = true
    return view
  }

  func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
    nsView.material = material
    nsView.state = .active
  }
}

// MARK: - Always-Active Hover Tracking Container (works even when app is in background)

final class HoverTrackingContainerView: NSView {
  var onHoverChanged: ((Bool) -> Void)?
  private var trackingArea: NSTrackingArea?

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let existing = trackingArea {
      removeTrackingArea(existing)
    }
    let area = NSTrackingArea(
      rect: bounds,
      options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
      owner: self,
      userInfo: nil
    )
    addTrackingArea(area)
    trackingArea = area
  }

  override func mouseEntered(with event: NSEvent) {
    super.mouseEntered(with: event)
    onHoverChanged?(true)
  }

  override func mouseExited(with event: NSEvent) {
    super.mouseExited(with: event)
    onHoverChanged?(false)
  }
}
