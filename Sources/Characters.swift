import AppKit
import QuartzCore

enum Art {
  static func image(_ name: String) -> CGImage {
    let url = Bundle.main.url(forResource: name, withExtension: "png")!
    return CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(url as CFURL, nil)!, 0, nil)!
  }

  static let deer = image("Deer")
  static let legs: [CGImage] = (0..<24).map { n in
    let phase = Double(n) * .pi / 12
    return raster(88) { c in
      c.translateBy(x: -39, y: -21)
      for side in [0, 1] {
        let swing = sin(phase + Double(side) * .pi)
        for front in [false, true] {
          let dir: Double = front ? 1 : -1
          let hip = CGPoint(x: (front ? 42 : 19) + Double(side) * 3, y: 18)
          let knee = CGPoint(x: hip.x + dir * (4 + 6 * swing), y: 8 + 3 * swing)
          let foot = CGPoint(x: knee.x + dir * (4 + 8 * swing), y: 2 + 6 * abs(swing))
          let color = side == 0 ? 0x512e2d : 0xa15e3b
          line(c, hip, knee, 4.2, color)
          line(c, knee, foot, 3.2, color)
          line(c, foot, CGPoint(x: foot.x + 3 * dir, y: foot.y - 1), 3.5, 0x37202a)
        }
      }
      c.draw(deer, in: CGRect(x: 0, y: 0, width: 78, height: 61))
    }
  }

  static let worker: [CGImage] = (0..<24).map { n in
    let phase = Double(n) * .pi / 12
    let step = sin(phase)
    let lift = pow(max(0, sin(phase - 0.6)), 2)
    return raster(100) { c in
      c.translateBy(x: -16, y: -26)
      func dot(_ x: Double, _ y: Double, _ r: Double, _ color: Int) {
        c.setFillColor(NSColor(hex: color).cgColor)
        c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
      }
      for d in [-1.0, 1.0] {
        let foot = CGPoint(x: 5.5 * d * step, y: 1.8 + max(0, d * cos(phase) * 3))
        line(c, CGPoint(x: 0, y: 12), foot, 4.7, 0x21324a)
        line(c, foot, CGPoint(x: foot.x + 3, y: foot.y), 3.8, 0x402637)
      }
      c.translateBy(x: 0, y: abs(step) * 1.6)
      line(c, CGPoint(x: 0, y: 11), CGPoint(x: 3, y: 20), 10, 0xc33237)
      line(c, CGPoint(x: -2, y: 20), CGPoint(x: -10, y: 17 + step), 3.4, 0xffbd44)
      dot(4, 25, 6, 0x703b31)
      dot(6, 25, 4.8, 0xffc698)
      dot(9, 26, 1, 0x1d2437)
      dot(3, 29, 6, 0x006976)
      dot(1, 35, 2.7, 0xf6fdff)
      line(c, CGPoint(x: -2, y: 29), CGPoint(x: 10, y: 29), 3, 0x63d4c0)
      line(c, CGPoint(x: -1, y: 21), CGPoint(x: 8, y: 21), 3.1, 0xffbd44)
      let blade = CGPoint(x: 24 + 3 * lift, y: 2 + 15 * lift)
      line(c, CGPoint(x: 2, y: 18), blade, 2, 0x663a2a)
      line(c, CGPoint(x: 3, y: 18), CGPoint(x: 13, y: 10 + 6 * lift), 4.6, 0xff5440)
      dot(13, 10 + 6 * lift, 2.7, 0x15344b)
      line(
        c, CGPoint(x: blade.x - 3, y: blade.y + 5), CGPoint(x: blade.x + 4, y: blade.y - 1), 4.2,
        0x5c7b99)
      line(c, blade, CGPoint(x: blade.x + 5, y: blade.y - 1), 1.5, 0xe9f9ff)
      // A bit of powder rides up with the blade, then leaves it on a
      // ballistic arc. The last grains disappear into the next drift.
      if n < 9 && lift > 0 {
        dot(blade.x + 2, blade.y + 3, 3 * lift, 0xf4fcff)
      }
      for i in 0...6 {
        let a = Double(i)
        let u = (Double(n) - 7 - a * 0.35) / 14
        guard u >= 0 && u < 1 else { continue }
        let x = 29 + u * (16 + 2.9 * a)
        let y = 18 + (78 + 16 * sin(2 * a)) * u * (1 - u) - u * 9
        let radius = (2.5 - 0.19 * a) * min(1, (1 - u) * 3)
        dot(x, y, radius, i % 2 == 0 ? 0xffffff : 0xcfeeff)
      }
    }
  }
}

final class Flight {
  let team: CALayer
  private let reins = CAShapeLayer()
  private var deer: [CALayer] = []
  private let packages: [CALayer]
  private let bounds: CGRect
  var target: CGPoint

  init(_ parent: CALayer, target: CGPoint) {
    self.bounds = parent.bounds
    self.target = target
    team = layer(parent, CGRect(x: 0, y: 0, width: 336, height: 100))
    team.isHidden = true
    reins.frame = team.bounds
    reins.strokeColor = NSColor(hex: 0xffc96b).cgColor
    reins.fillColor = nil
    reins.lineWidth = 1.4
    team.addSublayer(reins)
    _ = layer(team, CGRect(x: 0, y: 0, width: 126, height: 84), image: Art.image("Sleigh"))
    for i in 0..<3 {
      deer.append(layer(team, CGRect(x: 125 + i * 71, y: 12, width: 72, height: 72)))
    }
    packages = (0..<3).map { i in
      let w = [21, 24, 19][i]
      let gift = layer(
        parent, CGRect(x: 0, y: 0, width: w, height: w + 2), image: Art.image("Gift" + String(i)))
      gift.isHidden = true
      return gift
    }
  }

  func update(_ delivery: Delivery, now: Double) {
    let w = bounds.width
    let t = delivery.start.map { now - $0 }
    func altitude(_ t: Double) -> Double {
      bounds.height * 0.63 + 23 * sin(t * 1.33) + 5 * sin(t * 3)
    }
    team.isHidden = t == nil
    if let t {
      team.frame.origin = CGPoint(x: Delivery.sleighX(t, width: w), y: altitude(t))
      let path = CGMutablePath()
      var last = CGPoint(x: 91, y: 50)
      path.move(to: last)
      for (i, d) in deer.enumerated() {
        let phase = t * 1.25 + Double(i) * 0.32
        d.contents = Art.legs[Int(phase * 24) % 24]
        d.position.y = 39 + Double(i) * 8 + sin(phase * 2 * Double.pi) * 3
        let end = CGPoint(x: d.position.x + 9, y: d.position.y + 2)
        path.addQuadCurve(to: end, control: CGPoint(x: (last.x + end.x) / 2, y: last.y - 15))
        last = end
      }
      reins.path = path
    }
    for (i, gift) in packages.enumerated() {
      let end = CGPoint(x: target.x + Delivery.offsets[i], y: target.y + gift.bounds.height / 2)
      let release = Delivery.release(i, tree: target.x, width: w)
      gift.position = end
      gift.opacity = 1
      gift.setAffineTransform(.identity)
      if let t, t >= release {
        gift.isHidden = false
        let u = min(1, (t - release) / Delivery.fall)
        let x = Delivery.sleighX(release, width: w) + 51
        let y = altitude(release) + 12
        gift.position = CGPoint(
          x: x + (end.x - x) * u + 18 * sin(u * Double.pi),
          y: y + (end.y - y) * u * u + Delivery.landingOffset(t - release))
        gift.setAffineTransform(CGAffineTransform(rotationAngle: 0.45 * sin(2 * Double.pi * u)))
      } else {
        gift.isHidden = !delivery.hasGifts
        gift.opacity = Float(t.map(Delivery.oldOpacity) ?? 1)
      }
    }
  }
}
