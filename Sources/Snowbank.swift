import AppKit
import QuartzCore

final class Bank {
  private let snow: CALayer
  private let edge: CALayer
  private let worker: CALayer
  private let width: CGFloat
  private let cut = CAShapeLayer()
  private var lastHeight = -1.0

  // Rasterize the stationary detail only at layout changes. During growth
  // Core Animation scales two narrow strips. A moving mask removes the snow.
  private static func render(_ profile: SnowProfile, foreground: Bool) -> CGImage {
    let width = profile.width
    let c = CGContext(
      data: nil, width: Int(ceil(width * 2)), height: 72,
      bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: 2, y: 2)
    func band(
      _ shape: (Double) -> Double, _ bottom: Int, _ top: Int, _ limit: Double, _ rim: Double
    ) {
      let line = CGMutablePath()
      line.move(to: .zero)
      for x in stride(from: 1.0, to: width, by: 1.0) {
        line.addLine(to: CGPoint(x: x, y: 25 * shape(x)))
      }
      line.addLine(to: CGPoint(x: width, y: 0))
      c.saveGState()
      c.addPath(line)
      c.clip()
      let colors = [NSColor(hex: bottom).cgColor, NSColor(hex: top).cgColor] as CFArray
      let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil)!
      c.drawLinearGradient(
        gradient, start: .zero, end: CGPoint(x: 0, y: limit), options: .drawsAfterEndLocation)
      c.restoreGState()
      c.addPath(line)
      c.setStrokeColor(NSColor.white.withAlphaComponent(0.83).cgColor)
      c.setLineWidth(rim)
      c.setLineJoin(.round)
      c.strokePath()
    }
    if foreground {
      band(profile.lip, 0x9cbbdd, 0xe3f3ff, 9, 0.75)
    } else {
      band(profile.height, 0xc0daf1, 0xffffff, 21, 1)
      band(profile.crest, 0xa9c9e9, 0xe4f4ff, 17, 0.65)
      // Fixed flecks of light, with no random changes during playback.
      for i in 1...max(1, Int(width / 5)) {
        let n = Double(i)
        let x = n * 5 + sin(n * 2.3) * 2.4
        let y = profile.height(at: x) * (16 + sin(n * 10.61) * 5)
        let size = 1.0 + 0.52 * cos(n * 4.3)
        c.setFillColor(NSColor.white.withAlphaComponent(0.66).cgColor)
        c.fillEllipse(in: CGRect(x: x, y: y, width: size, height: size))
      }
    }
    return c.makeImage()!
  }

  init(_ parent: CALayer, stage: CALayer, treeX: CGFloat) {
    width = parent.bounds.width
    let profile = SnowProfile(width: width, treeX: treeX)
    snow = layer(parent, parent.bounds, image: Self.render(profile, foreground: false))
    edge = layer(stage, parent.frame, image: Self.render(profile, foreground: true))
    // The top of the snow tucks behind the tree. A shallow lip in front
    // covers just the bottoms of the trunk and parcels.
    edge.zPosition = 1
    for strip in [snow, edge] {
      strip.anchorPoint = .zero
      strip.position = .zero
    }
    edge.position = parent.frame.origin
    let boundary = CGMutablePath()
    boundary.move(to: .zero)
    boundary.addQuadCurve(to: CGPoint(x: 14, y: 36), control: CGPoint(x: 0, y: 30))
    boundary.addLine(to: CGPoint(x: width + 20, y: 36))
    boundary.addLine(to: CGPoint(x: width + 20, y: 0))
    boundary.closeSubpath()
    cut.path = boundary
    cut.anchorPoint = .zero
    cut.bounds = CGRect(x: 0, y: 0, width: width + 20, height: 36)
    worker = layer(parent, CGRect(x: 0, y: 0, width: 112, height: 112))
  }

  func removeForeground() { edge.removeFromSuperlayer() }

  func update(_ drift: Drift, pile: PileSize) {
    let h = drift.coverage * pile.height
    if h != lastHeight {
      for strip in [snow, edge] {
        strip.isHidden = h <= 0
        strip.bounds.size = CGSize(width: width, height: 36 * h / 25)
      }
      lastHeight = h
    }
    guard let progress = drift.clearing else {
      if !worker.isHidden {
        worker.isHidden = true
        snow.mask = nil
        edge.mask = nil
      }
      return
    }
    let x = progress * (width + 60) - 30
    let left = x + 26
    if snow.mask == nil {
      snow.mask = cut
      let lower = CAShapeLayer()
      lower.anchorPoint = .zero
      lower.bounds = cut.bounds
      lower.path = cut.path
      edge.mask = lower
    }
    cut.position = CGPoint(x: left, y: 0)
    edge.mask?.position = cut.position
    worker.isHidden = false
    worker.position = CGPoint(x: x + 18, y: 29)
    worker.contents = Art.worker[Int((x + 30) * 0.64) % 24]
    worker.opacity = Float(max(0, min(1, (x + 30) / 24, (width + 30 - x) / 24)))
  }
}
