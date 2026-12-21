import AppKit
import ServiceManagement

private final class Backdrop: NSView {
  override func draw(_ dirtyRect: NSRect) {
    NSGradient(starting: NSColor(hex: 0x131c2a), ending: NSColor(hex: 0x243951))?.draw(
      in: bounds, angle: 90)
    let c = NSGraphicsContext.current!.cgContext
    for i in 0..<44 {
      let x = CGFloat((i * 179 + 29) % 332)
      let y = bounds.height - CGFloat((i * i * 7 + i * 3) % 84)
      c.setFillColor(NSColor.white.withAlphaComponent(0.08 + 0.04 * CGFloat(i % 5)).cgColor)
      let d = CGFloat(i % 3 + 1)
      c.fillEllipse(in: CGRect(x: x, y: y, width: d, height: d))
    }
    for y in [59.0, bounds.height - 121] {
      NSColor.white.withAlphaComponent(0.13).setFill()
      NSRect(x: 18, y: y, width: bounds.width - 36, height: 1).fill()
    }
  }
}

private final class PaletteButton: NSButton {
  var palette = Theme.classic
  override func draw(_ dirtyRect: NSRect) {
    let selected = state == .on
    let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 8, yRadius: 8)
    NSColor.white.withAlphaComponent(isHighlighted ? 0.2 : selected ? 0.13 : 0.055).setFill()
    outline.fill()
    if selected {
      NSColor(hex: 0xffd692).setStroke()
      outline.lineWidth = 1.4
      outline.stroke()
    }
    let label = palette.rawValue as NSString
    let attributes: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: 11.5, weight: .medium),
      .foregroundColor: NSColor.white,
    ]
    let size = label.size(withAttributes: attributes)
    label.draw(at: CGPoint(x: (bounds.width - size.width) / 2, y: 27), withAttributes: attributes)
    for (i, hex) in palette.colors.enumerated() {
      let x = bounds.midX + CGFloat(i - 2) * 13
      NSColor(hex: hex).setFill()
      NSBezierPath(ovalIn: NSRect(x: x - 4.5, y: 11, width: 9, height: 9)).fill()
      NSColor.white.withAlphaComponent(0.7).setFill()
      NSBezierPath(ovalIn: NSRect(x: x - 2.5, y: 12, width: 3, height: 3)).fill()
    }
  }
  override var isFlipped: Bool { true }
}

final class Panel: NSViewController {
  var settings = Settings()
  var onChange: ((Settings) -> Void)?
  var onSend: (() -> Void)?
  var onShovel: (() -> Void)?
  private let shovel = NSButton()
  private let login = NSSwitch()
  private let time = NSTextField(labelWithString: "")
  private var choices: [PaletteButton] = []
  private var values: [NSTextField] = []

  override func loadView() {
    let host = Backdrop(frame: NSRect(x: 0, y: 0, width: 332, height: 600))
    host.appearance = NSAppearance(named: .darkAqua)
    view = host
    preferredContentSize = host.frame.size
    func place(_ item: NSView, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
      item.frame = NSRect(x: x, y: 600 - y - h, width: w, height: h)
      host.addSubview(item)
    }
    func label(_ text: String, _ y: CGFloat) {
      let field = NSTextField(labelWithString: text)
      field.font = .systemFont(ofSize: 13, weight: .semibold)
      field.textColor = NSColor(hex: 0xf4f6ff)
      place(field, 18, y, 205, 19)
    }
    let icon = NSImageView(
      image: NSImage(cgImage: Art.image("Icon"), size: NSSize(width: 48, height: 48)))
    place(icon, 14, 15, 48, 48)
    let name = NSTextField(labelWithString: "Twinkle")
    name.font = .systemFont(ofSize: 22, weight: .bold)
    place(name, 68, 24, 115, 29)
    time.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
    time.textColor = NSColor(hex: 0xbbcee4)
    time.alignment = .right
    place(time, 185, 31, 128, 18)
    let send = NSButton(
      title: "Send Santa",
      image: NSImage(systemSymbolName: "gift.fill", accessibilityDescription: nil)!,
      target: self, action: #selector(sendSanta))
    send.bezelStyle = .rounded
    send.bezelColor = NSColor(hex: 0xc7374d)
    send.controlSize = .large
    send.imagePosition = .imageLeading
    place(send, 11, 69, 157, 40)
    shovel.title = "Shovel Now"
    shovel.target = self
    shovel.action = #selector(shovelNow)
    shovel.bezelStyle = .rounded
    shovel.image = NSImage(systemSymbolName: "snowflake", accessibilityDescription: nil)
    shovel.imagePosition = .imageLeading
    shovel.controlSize = .large
    shovel.isEnabled = settings.snow > 0
    shovel.toolTip = "Preview the shoveler with snowfall turned on"
    place(shovel, 164, 69, 157, 40)

    func segments(_ titles: [String], _ selected: String, _ y: CGFloat, _ tag: Int) {
      let control = NSSegmentedControl(
        labels: titles, trackingMode: .selectOne,
        target: self, action: #selector(segmentChanged(_:)))
      control.segmentDistribution = .fillEqually
      control.selectedSegment = titles.firstIndex(of: selected)!
      control.tag = tag
      control.setAccessibilityLabel(tag == 0 ? "Bulb style" : "Effect")
      place(control, 16, y, 300, 29)
    }
    label("Bulb style", 130)
    segments(
      Bulb.allCases.map { $0.rawValue.capitalized }, settings.bulb.rawValue.capitalized, 152, 0)
    label("Color theme", 190)
    for (i, palette) in Theme.allCases.enumerated() {
      let button = PaletteButton(
        title: palette.rawValue, target: self, action: #selector(themeChanged(_:)))
      button.palette = palette
      button.isBordered = false
      button.setButtonType(.radio)
      button.setAccessibilityLabel(palette.rawValue)
      button.state = settings.theme == palette ? .on : .off
      choices.append(button)
      place(button, CGFloat(17 + i % 3 * 101), CGFloat(211 + i / 3 * 54), 96, 49)
    }
    label("Effect", 322)
    segments(
      Effect.allCases.map { $0.rawValue.capitalized }, settings.effect.rawValue.capitalized, 343, 1)
    for (i, title) in ["Brightness", "Snowfall", "Dock width"].enumerated() {
      let y = CGFloat(i == 2 ? 493 : 386 + i * 35)
      label(title, y)
      let amount = [settings.brightness, settings.snow, settings.dockWidth ?? 0.20][i]
      let slider = NSSlider(
        value: amount, minValue: i == 2 ? 0.20 : 0, maxValue: 1, target: self,
        action: #selector(slid(_:)))
      slider.tag = i
      slider.isContinuous = true
      slider.trackFillColor = NSColor(hex: i == 0 ? 0xffcf76 : 0x8ad6fa)
      slider.setAccessibilityLabel(title)
      place(slider, 103, y - 3, 166, 24)
      if i == 2 {
        slider.toolTip = "Match the width of your Dock. Slide all the way left for Auto."
      }
      let value = NSTextField(
        labelWithString: i == 2 && settings.dockWidth == nil ? "Auto" : percent(amount))
      value.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
      value.alignment = .right
      values.append(value)
      place(value, 270, y + 1, 44, 19)
    }
    label("Pile depth", 457)
    let pile = NSSegmentedControl(
      labels: PileSize.allCases.map(\.rawValue), trackingMode: .selectOne, target: self,
      action: #selector(depthChanged(_:)))
    pile.segmentDistribution = .fillEqually
    pile.controlSize = .small
    pile.selectedSegment = PileSize.allCases.firstIndex(of: settings.pile)!
    pile.setAccessibilityLabel("Snow pile depth")
    pile.toolTip = "Set the height of the snowbank without changing how fast snow falls."
    place(pile, 101, 452, 215, 27)
    let hint = NSTextField(labelWithString: "Slide Dock width all the way left for Auto.")
    hint.font = .systemFont(ofSize: 11)
    hint.textColor = NSColor(hex: 0xbbcee4)
    place(hint, 18, 519, 300, 17)
    label("Open at login", 562)
    login.target = self
    login.action = #selector(toggleLogin)
    login.setAccessibilityLabel("Open at login")
    place(login, 124, 556, 44, 30)
    let quit = NSButton(
      title: "Quit Twinkle", target: NSApp, action: #selector(NSApplication.terminate(_:)))
    quit.bezelStyle = .rounded
    quit.keyEquivalent = "q"
    place(quit, 204, 555, 113, 32)
  }

  override func viewWillAppear() {
    super.viewWillAppear()
    refreshLogin()
  }

  func updateTime(_ delivery: Delivery, now: Double) {
    let seconds = max(0, Int(ceil(delivery.next - now)))
    time.stringValue =
      delivery.start != nil
      ? "Santa is flying" : String(format: "Santa in %d:%02d", seconds / 60, seconds % 60)
  }
  private func percent(_ amount: Double) -> String { String(Int((amount * 100).rounded())) + "%" }

  @objc private func shovelNow() { onShovel?() }
  @objc private func sendSanta() { onSend?() }
  @objc private func themeChanged(_ sender: PaletteButton) {
    settings.theme = sender.palette
    for item in choices {
      item.state = item === sender ? .on : .off
      item.needsDisplay = true
    }
    onChange?(settings)
  }
  @objc private func segmentChanged(_ sender: NSSegmentedControl) {
    let i = sender.selectedSegment
    if sender.tag == 0 {
      settings.bulb = Bulb.allCases[i]
    } else {
      settings.effect = Effect.allCases[i]
    }
    onChange?(settings)
  }
  @objc private func depthChanged(_ sender: NSSegmentedControl) {
    guard PileSize.allCases.indices.contains(sender.selectedSegment) else { return }
    settings.pileSize = PileSize.allCases[sender.selectedSegment]
    onChange?(settings)
  }
  @objc private func slid(_ sender: NSSlider) {
    let amount = sender.doubleValue
    switch sender.tag {
    case 0: settings.brightness = amount
    case 1:
      settings.snow = amount
      shovel.isEnabled = amount > 0
    default: settings.dockWidth = amount < 0.205 ? nil : amount
    }
    values[sender.tag].stringValue =
      sender.tag == 2 && settings.dockWidth == nil ? "Auto" : percent(amount)
    onChange?(settings)
  }
  private func refreshLogin() {
    login.state = SMAppService.mainApp.status == .enabled ? .on : .off
  }
  @objc private func toggleLogin() {
    let service = SMAppService.mainApp
    do {
      if login.state == .on {
        if service.status != .requiresApproval { try service.register() }
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
      } else {
        try service.unregister()
      }
    } catch {
      let alert = NSAlert(error: error)
      alert.informativeText += "\nMove Twinkle to Applications and try again."
      alert.runModal()
    }
    refreshLogin()
  }
}
