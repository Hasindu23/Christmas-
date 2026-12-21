import AppKit
import QuartzCore

extension NSColor {
  convenience init(hex: Int, alpha: CGFloat = 1) {
    self.init(
      srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255,
      blue: CGFloat(hex & 255) / 255, alpha: alpha)
  }
}

func raster(_ size: CGFloat, draw: (CGContext) -> Void) -> CGImage {
  let pixels = Int(size * 3)
  let c = CGContext(
    data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.scaleBy(x: 3, y: 3)
  c.translateBy(x: size / 2, y: size / 2)
  draw(c)
  return c.makeImage()!
}

func glow(_ c: CGContext, _ color: NSColor, radius: CGFloat, center: CGPoint = .zero) {
  let colors = [0.95, 0.55, 0.19, 0.045, 0].map { color.withAlphaComponent($0).cgColor }
  let g = CGGradient(
    colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
    locations: [0, 0.16, 0.37, 0.72, 1])!
  c.drawRadialGradient(
    g, startCenter: center, startRadius: 0, endCenter: center,
    endRadius: radius, options: [])
}

func line(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, _ width: CGFloat, _ hex: Int) {
  c.setStrokeColor(NSColor(hex: hex).cgColor)
  c.setLineCap(.round)
  c.setLineWidth(width)
  c.move(to: a)
  c.addLine(to: b)
  c.strokePath()
}

private func lamp(_ bulb: Bulb, _ hex: Int) -> CGImage {
  raster(82) { c in
    let color = NSColor(hex: hex)
    let r: CGFloat = bulb == .globe ? 7.6 : (bulb == .fairy ? 3.3 : 6.1)
    let h: CGFloat = bulb == .vintage ? 10.2 : r
    let cap = r * 0.78
    glow(c, color, radius: bulb == .fairy ? 21 : 40)
    // A ridged bakelite socket and a narrow brass contact.
    c.setFillColor(NSColor(hex: 0x102f29).cgColor)
    c.addPath(
      CGPath(
        roundedRect: CGRect(x: -cap, y: h - 1, width: cap * 2, height: 7),
        cornerWidth: 1.4, cornerHeight: 1.4, transform: nil))
    c.fillPath()
    for x in [-0.72, -0.24, 0.24, 0.72] {
      let xx = cap * x
      line(c, CGPoint(x: xx, y: h + 1), CGPoint(x: xx, y: h + 5), 0.7, 0x447068)
    }
    line(c, CGPoint(x: -cap, y: h), CGPoint(x: cap, y: h), 1.6, 0xc99b54)
    let glass = CGMutablePath()
    if bulb == .vintage {
      glass.move(to: CGPoint(x: -4.1, y: h - 0.4))
      glass.addCurve(
        to: CGPoint(x: 0, y: -h), control1: CGPoint(x: -9, y: 3),
        control2: CGPoint(x: -4.5, y: -8.5))
      glass.addCurve(
        to: CGPoint(x: 4.1, y: h - 0.4), control1: CGPoint(x: 4.5, y: -8.5),
        control2: CGPoint(x: 9, y: 3))
      glass.closeSubpath()
    } else {
      glass.addEllipse(in: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
    }
    c.saveGState()
    c.addPath(glass)
    c.clip()
    c.scaleBy(x: r, y: h)
    let colors = [
      NSColor.white, color.blended(withFraction: 0.62, of: .white)!, color,
      color.blended(withFraction: 0.48, of: .black)!,
    ].map(\.cgColor)
    let g = CGGradient(
      colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
      locations: [0, 0.26, 0.68, 1])!
    let center = CGPoint(x: -0.08, y: 0.08)
    c.drawRadialGradient(
      g, startCenter: center, startRadius: 0, endCenter: .zero, endRadius: 1.04,
      options: .drawsAfterEndLocation)
    c.setFillColor(NSColor.white.withAlphaComponent(0.8).cgColor)
    c.fillEllipse(in: CGRect(x: -0.64, y: 0.12, width: 0.17, height: 0.47))
    c.restoreGState()
    c.addPath(glass)
    c.setLineWidth(0.65)
    c.setStrokeColor(NSColor.white.withAlphaComponent(0.52).cgColor)
    c.strokePath()
  }
}

func layer(_ parent: CALayer, _ frame: CGRect, image: CGImage? = nil) -> CALayer {
  let item = CALayer()
  item.frame = frame
  item.contents = image
  parent.addSublayer(item)
  return item
}

func wire(_ parent: CALayer, _ path: CGPath, width: CGFloat) {
  for highlight in [false, true] {
    let shape = CAShapeLayer()
    shape.frame = parent.bounds
    shape.path = path
    shape.lineWidth = highlight ? width * 0.32 : width
    shape.position.y += highlight ? width * 0.21 : 0
    shape.strokeColor = NSColor(hex: highlight ? 0x50736a : 0x102921).cgColor
    shape.fillColor = nil
    parent.addSublayer(shape)
  }
}

final class Garland {
  private var lamps: [CALayer] = []
  private var images: [CGImage] = []
  private let settings: Settings

  init(_ settings: Settings) {
    self.settings = settings
    images = settings.theme.colors.map { lamp(settings.bulb, $0) }
  }

  func hang(on parent: CALayer, at hook: CGPoint, index: Int, scale: CGFloat) {
    let angle = sin(Double(index) * 4.712 + 0.65) * 0.15
    let h: CGFloat = settings.bulb == .vintage ? 16 : (settings.bulb == .fairy ? 9 : 13)
    let center = CGPoint(x: hook.x + sin(angle) * h * scale, y: hook.y - cos(angle) * h * scale)
    let size = 82 * scale
    let item = layer(
      parent, CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size),
      image: images[index % images.count])
    item.setAffineTransform(CGAffineTransform(rotationAngle: angle))
    lamps.append(item)
  }

  func string(on parent: CALayer, top: CGFloat) {
    let w = parent.bounds.width
    let spans = max(2, Int((w / 310).rounded()))
    let count = spans * (settings.bulb == .fairy ? 12 : 7)
    let path = CGMutablePath()
    let length = w / CGFloat(spans)
    path.move(to: CGPoint(x: 0, y: top))
    for i in 0..<spans {
      path.addQuadCurve(
        to: CGPoint(x: CGFloat(i + 1) * length, y: top),
        control: CGPoint(x: (CGFloat(i) + 0.5) * length, y: top - 30))
    }
    wire(parent, path, width: 2.7)
    for i in 0..<count {
      let x = (CGFloat(i) + 0.5) * w / CGFloat(count)
      let f = (x / length).truncatingRemainder(dividingBy: 1)
      hang(on: parent, at: CGPoint(x: x, y: top - 60 * f * (1 - f)), index: i, scale: 1)
    }
  }

  func illuminate(_ settings: Settings) {
    for (i, item) in lamps.enumerated() {
      item.opacity = Float(settings.brightness)
      item.removeAnimation(forKey: "shine")
      guard settings.effect != .steady else { continue }
      // Sample a periodic curve once and let the compositor interpolate it.
      let animation = CAKeyframeAnimation(keyPath: "opacity")
      animation.values = (0...96).map { n -> NSNumber in
        let t = Double(n % 96) / 12
        return NSNumber(value: settings.effect.intensity(t, index: i) * settings.brightness)
      }
      animation.duration = 8
      animation.repeatCount = .infinity
      animation.beginTime = 0.001
      item.add(animation, forKey: "shine")
    }
  }
}
