import AppKit
import QuartzCore

// WindowServer bounds use a top-left origin on the primary display. Window titles,
// app contents and the Accessibility API aren't needed for the Dock geometry.
struct Dock: Equatable {
  var x: CGFloat
  var base: CGFloat
  var width: CGFloat

  static func locate(on screen: NSScreen, widthFraction: Double?) -> Dock {
    let f = screen.frame
    let v = screen.visibleFrame
    let height = max(0, v.minY - f.minY)
    func centered(_ fraction: Double) -> Dock {
      let width = (v.width * fraction).rounded()
      return Dock(x: (v.midX - width / 2).rounded(), base: max(5, height), width: width)
    }
    if let fraction = widthFraction { return centered(fraction) }
    let screenTop = NSScreen.screens.first?.frame.maxY ?? f.maxY
    let entries =
      CGWindowListCopyWindowInfo(
        [.optionOnScreenOnly, .excludeDesktopElements],
        kCGNullWindowID) as? [[String: Any]] ?? []
    for entry in entries where entry[kCGWindowOwnerName as String] as? String == "Dock" {
      guard let info = entry[kCGWindowBounds as String] as? [String: Any],
        let rect = CGRect(dictionaryRepresentation: info as CFDictionary)
      else { continue }
      let bottom = screenTop - rect.maxY - f.minY
      guard abs(bottom) < 26, rect.height >= 24, rect.height <= 240,
        rect.width > rect.height * 1.8, rect.width < f.width,
        abs(rect.midX - f.midX) < 50
      else { continue }
      return Dock(
        x: (rect.minX - f.minX).rounded(), base: height > 4 ? height : rect.height,
        width: rect.width.rounded())
    }
    // Hidden or side Docks have no persistent horizontal top edge.
    return centered(0.86)
  }
}

final class Snowfall {
  private let field: CALayer
  private let flake = raster(12) { c in
    glow(c, .white, radius: 6)
    c.setFillColor(NSColor.white.cgColor)
    c.fillEllipse(in: CGRect(x: -1.7, y: -1.7, width: 3.4, height: 3.4))
  }

  init(_ parent: CALayer) { field = layer(parent, parent.bounds) }

  func stopAt(_ dock: Dock) {
    let b = field.bounds
    let p = CGMutablePath()
    p.addRect(b)
    p.addRect(CGRect(x: dock.x, y: 0, width: dock.width, height: dock.base))
    let clip = CAShapeLayer()
    clip.frame = b
    clip.path = p
    clip.fillRule = .evenOdd
    field.mask = clip
  }

  func density(_ amount: Double) {
    // Add/remove only the difference while dragging the slider, preserving
    // the trajectories of all the flakes already in motion.
    let b = field.bounds
    let count = Int(min(720, b.width * b.height / 3300) * amount)
    let existing = field.sublayers?.count ?? 0
    if count < existing {
      field.sublayers?.suffix(existing - count).forEach { $0.removeFromSuperlayer() }
      return
    }
    for _ in existing..<count {
      let depth = Double.random(in: 0.36...1)
      let size = 14.6 * depth
      let item = layer(field, CGRect(x: 0, y: 0, width: size, height: size), image: flake)
      item.opacity = Float(depth * 0.76)
      let x = CGFloat.random(in: -30...b.width + 30)
      let phase = Double.random(in: 0...6.28)
      let wind = Double.random(in: 13...40)
      let animation = CAKeyframeAnimation(keyPath: "position")
      animation.values = (0...80).map { n -> NSValue in
        let u = Double(n) / 80
        let dx = wind * sin(phase + 13 * u) + 9 * cos(phase + 27 * u)
        return NSValue(point: CGPoint(x: x + dx, y: (b.height + 24) * (1 - u) - 12))
      }
      animation.duration = (b.height + 24) / (25 + depth * 44)
      animation.repeatCount = .infinity
      animation.timeOffset = Double.random(in: 0..<animation.duration)
      item.add(animation, forKey: "fall")
    }
  }
}

final class Scene {
  let screen: NSScreen
  private let window: NSWindow
  private let root = CALayer()
  private let top: CALayer
  private let stage: CALayer
  private let snow: Snowfall
  private var garland: Garland!
  private var bank: Bank!
  private var flight: Flight!
  private var dock: Dock
  private(set) var drift: Drift
  private let ledge = CALayer()
  private var pine: CALayer!
  private var tree: CGPoint {
    CGPoint(x: min(root.bounds.width - 54, dock.x + dock.width - 43), y: dock.base + 1)
  }
  private var settings: Settings

  init(_ screen: NSScreen, settings: Settings, previous: Drift?) {
    self.screen = screen
    drift = previous ?? Drift(covered: settings.snow > 0)
    self.settings = settings
    dock = Dock.locate(on: screen, widthFraction: settings.dockWidth)
    let frame = screen.frame
    let bounds = CGRect(origin: .zero, size: frame.size)
    window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.ignoresMouseEvents = true
    window.isReleasedWhenClosed = false
    window.isExcludedFromWindowsMenu = true
    window.collectionBehavior = [
      .canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary,
    ]
    window.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue - 1)
    let host = NSView(frame: bounds)
    root.frame = bounds
    root.masksToBounds = true
    root.contentsScale = screen.backingScaleFactor
    host.layer = root
    host.wantsLayer = true
    window.contentView = host
    top = layer(root, bounds)
    snow = Snowfall(root)
    stage = layer(root, bounds)
    window.setFrame(frame, display: true)
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    snow.density(settings.snow)
    decorate()
    CATransaction.commit()
    window.orderFrontRegardless()
  }

  func close() { window.close() }

  private func decorate() {
    top.sublayers = nil
    stage.sublayers = nil
    garland = Garland(settings)
    let inset = max(25, screen.frame.maxY - screen.visibleFrame.maxY, screen.safeAreaInsets.top)
    garland.string(on: top, top: root.bounds.height - inset - 4)
    stage.addSublayer(ledge)
    pine = layer(
      stage, CGRect(x: tree.x - 50, y: tree.y, width: 100, height: 122), image: Art.image("Pine"))
    _ = layer(pine, CGRect(x: 22, y: 88, width: 56, height: 56), image: Art.image("Star"))
    for row in 0..<4 {
      let half = CGFloat(32 - row * 6)
      let y = CGFloat(37 + row * 18)
      let path = CGMutablePath()
      path.move(to: CGPoint(x: 50 - half, y: y))
      path.addQuadCurve(to: CGPoint(x: 50 + half, y: y + 4), control: CGPoint(x: 50, y: y - 13))
      wire(pine, path, width: 1.25)
      let count = 7 - row
      for j in 0..<count {
        let u = CGFloat(j) / CGFloat(count - 1)
        let hook = CGPoint(x: 50 - half + 2 * half * u, y: y - 26 * u * (1 - u) + 4 * u * u)
        garland.hang(
          on: pine, at: hook, index: row * 7 + j, scale: settings.bulb == .fairy ? 0.54 : 0.36)
      }
    }
    garland.illuminate(settings)
    flight = Flight(stage, target: tree)
    layoutDock()
  }

  private func layoutDock() {
    snow.stopAt(dock)
    ledge.frame = CGRect(x: dock.x, y: dock.base, width: dock.width, height: 50)
    ledge.sublayers = nil
    bank?.removeForeground()
    bank = Bank(ledge, stage: stage, treeX: tree.x - dock.x)
    bank.update(drift, pile: settings.pile)
    pine.frame.origin = CGPoint(x: tree.x - 50, y: tree.y)
    flight.target = tree
  }

  func apply(_ new: Settings) {
    let previous = settings
    settings = new
    if previous.theme != new.theme || previous.bulb != new.bulb {
      decorate()
    } else if previous.effect != new.effect || previous.brightness != new.brightness {
      garland.illuminate(new)
    }
    if previous.dockWidth != new.dockWidth { checkDock() }
    if previous.snow != new.snow {
      if previous.snow == 0 && new.snow > 0 { drift = Drift(covered: true) }
      snow.density(new.snow)
    }
  }

  func checkDock() {
    let location = Dock.locate(on: screen, widthFraction: settings.dockWidth)
    if location != dock {
      dock = location
      layoutDock()
    }
  }

  func shovel() { if settings.snow > 0 { drift.shovel() } }

  var clearing: Bool { drift.clearing != nil }
  func tick(_ delivery: Delivery, now: Double, delta: Double) {
    drift.advance(by: delta, amount: settings.snow, width: dock.width)
    bank.update(drift, pile: settings.pile)
    flight.update(delivery, now: now)
  }
}
