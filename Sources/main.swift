import AppKit
import CoreServices
import QuartzCore

// This window takes input only inside the controls. The full-screen scene
// windows stay click-through, even when Twinkle is the active application.
private final class ControlsWindow: NSWindow {
  override func cancelOperation(_ sender: Any?) { orderOut(sender) }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command {
      switch event.charactersIgnoringModifiers {
      case "w":
        orderOut(nil)
        return true
      case "q":
        NSApp.terminate(nil)
        return true
      default: break
      }
    }
    return super.performKeyEquivalent(with: event)
  }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
  private lazy var item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private lazy var controls: NSWindow = {
    let window = ControlsWindow(
      contentRect: panel.view.bounds, styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    window.title = "Twinkle Settings"
    window.appearance = NSAppearance(named: .darkAqua)
    window.isReleasedWhenClosed = false
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    window.level = .statusBar
    window.contentViewController = panel
    return window
  }()
  private let panel = Panel()
  private var settings = Settings.load()
  private var scenes: [Scene] = []
  private var delivery = Delivery(now: CACurrentMediaTime())
  private var lastFrame = CACurrentMediaTime()
  private var lastDockCheck = 0.0
  private var timer: Timer?

  func applicationDidFinishLaunching(_ notification: Notification) {
    let event = NSAppleEventManager.shared().currentAppleEvent
    let login =
      event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
      == OSType(keyAELaunchedAsLogInItem)
    if let button = item.button {
      let image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "Twinkle")
      image?.isTemplate = true
      button.image = image
      if image == nil { button.title = "✦" }
      button.toolTip = "Twinkle Settings"
      button.target = self
      button.action = #selector(toggle)
    }
    panel.settings = settings
    panel.onChange = { [weak self] new in
      guard let self else { return }
      self.settings = new
      new.save()
      self.refresh { self.scenes.forEach { $0.apply(new) } }
    }
    panel.onSend = { [weak self] in
      guard let self else { return }
      self.controls.orderOut(nil)
      self.delivery.send(at: CACurrentMediaTime())
      self.refresh()
    }
    panel.onShovel = { [weak self] in
      guard let self else { return }
      self.controls.orderOut(nil)
      self.refresh { self.scenes.forEach { $0.shovel() } }
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(rebuild),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(rebuild),
      name: NSWorkspace.didWakeNotification, object: nil)
    rebuild()
    if !login {
      DispatchQueue.main.async { [weak self] in self?.showControls() }
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    // The overlay is always visible, even with the settings window closed.
    showControls()
    return false
  }

  @objc private func rebuild() {
    let key = NSDeviceDescriptionKey("NSScreenNumber")
    var previous: [NSNumber: Drift] = [:]
    for scene in scenes {
      if let id = scene.screen.deviceDescription[key] as? NSNumber {
        previous[id] = scene.drift
      }
      scene.close()
    }
    scenes = NSScreen.screens.map { screen in
      let id = screen.deviceDescription[key] as? NSNumber
      return Scene(screen, settings: settings, previous: id.flatMap { previous[$0] })
    }
    refresh()
  }

  @objc private func toggle() {
    if controls.isVisible && controls.isOnActiveSpace {
      controls.orderOut(nil)
    } else {
      showControls(under: item.button?.window)
    }
  }

  private func showControls(under anchor: NSWindow? = nil) {
    let screen =
      anchor?.screen ?? NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) }
      ?? NSScreen.main
    if let screen {
      let area = screen.visibleFrame.insetBy(dx: 10, dy: 10)
      let size = controls.frame.size
      let center = anchor?.frame.midX ?? area.midX
      let x = max(area.minX, min(center - size.width / 2, area.maxX - size.width))
      let y = anchor == nil ? area.midY - size.height / 2 : area.maxY - size.height
      controls.setFrameOrigin(NSPoint(x: x.rounded(), y: max(area.minY, y.rounded())))
    }
    panel.updateTime(delivery, now: CACurrentMediaTime())
    NSApp.activate(ignoringOtherApps: true)
    controls.makeKeyAndOrderFront(nil)
  }

  private func refresh(_ change: () -> Void = {}) {
    let now = CACurrentMediaTime()
    delivery.tick(now)
    let delta = min(1, max(0, now - lastFrame))
    lastFrame = now
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    change()
    for scene in scenes {
      if now - lastDockCheck > 3 { scene.checkDock() }
      scene.tick(delivery, now: now, delta: delta)
    }
    CATransaction.commit()
    if now - lastDockCheck > 3 { lastDockCheck = now }
    if panel.isViewLoaded && controls.isVisible { panel.updateTime(delivery, now: now) }
    let moving = delivery.start != nil || scenes.contains { $0.clearing }
    let interval = moving ? 1.0 / 30 : 0.5
    guard timer?.timeInterval != interval else { return }
    timer?.invalidate()
    let next = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.refresh() }
    next.tolerance = interval * 0.08
    RunLoop.main.add(next, forMode: .common)
    timer = next
  }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.setActivationPolicy(.accessory)
application.delegate = delegate
application.run()
