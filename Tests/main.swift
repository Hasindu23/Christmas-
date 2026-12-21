import Foundation

let defaults = UserDefaults(suiteName: "TwinkleTest-\(UUID().uuidString)")!
var prefs = Settings()
assert(Settings.load(from: defaults) == prefs)
prefs.bulb = .fairy
prefs.theme = .aurora
prefs.effect = .wave
prefs.snow = 0.77
prefs.brightness = 0.54
prefs.save(to: defaults)
let oldData = defaults.data(forKey: "settings")!
let oldJSON = try! JSONSerialization.jsonObject(with: oldData) as! [String: Any]
assert(oldJSON["dockWidth"] == nil && Settings.load(from: defaults) == prefs)
prefs.dockWidth = 0.86
prefs.save(to: defaults)
assert(Settings.load(from: defaults) == prefs)
defaults.removeObject(forKey: "settings")
assert(Theme.allCases.count == 6 && Bulb.allCases.count == 3 && Effect.allCases.count == 4)
for effect in Effect.allCases {
  for bulb in 0..<100 {
    var previous = effect.intensity(0, index: bulb)
    for n in 1...96 {
      let intensity = effect.intensity(Double(n % 96) / 12, index: bulb)
      assert((0.5...1.0001).contains(intensity))
      assert(abs(intensity - previous) < 0.04)
      previous = intensity
    }
  }
}
print("Preferences, palettes and smooth light curves passed")

var snow = Drift()
snow.advance(by: 159, amount: 0.5, width: 500)
assert(snow.clearing == nil && snow.depth > 0.9)
snow.advance(by: 1, amount: 0.5, width: 500)
assert(snow.clearing == 0)
snow.advance(by: 5, amount: 0.5, width: 500)
assert(snow.clearing == 0.5)
snow.advance(by: 5, amount: 0.5, width: 500)
assert(snow.clearing == nil && snow.depth == 0)
snow.advance(by: 80, amount: 1, width: 500)
snow.advance(by: 0, amount: 0, width: 500)
assert(snow.clearing == nil && snow.depth == 0)
snow.shovel()
assert(snow.clearing == 0 && snow.depth >= 0.6)
snow.advance(by: 5, amount: 0.5, width: 500)
snow.shovel()
assert(snow.clearing == 0.5)
snow.advance(by: 5, amount: 0.5, width: 500)
assert(snow.clearing == nil && snow.depth == 0)
print("Snow accumulation, automatic and manual shoveling and shutoff passed")

var d = Delivery(now: 0)
d.tick(299.9)
assert(d.start == nil)
d.tick(300)
assert(d.start == 300 && d.next == 600)
d.tick(314)
assert(d.start == nil && d.hasGifts)
d.send(at: 325)
assert(d.start == 325 && d.hasGifts && d.next == 600)
d.send(at: 329)
d.tick(339)
assert(d.start == 339)
d.tick(353)
assert(d.start == nil)
d.tick(600)
assert(d.start == 600)
assert(Delivery.offsets.count == 3)
for width in [640.0, 1280, 1920, 2560, 3840, 5120, 6016] {
  for tree in [width * 0.5, width * 0.82, width - 54] {
    var prior = 0.0
    for i in 0..<3 {
      let t = Delivery.release(i, tree: tree, width: width)
      assert(t > prior && Delivery.oldOpacity(t) == 0)
      assert(t + Delivery.fall < Delivery.duration)
      assert((0...width).contains(Delivery.sleighX(t, width: width) + 51))
      assert((0...width).contains(tree + Delivery.offsets[i]))
      prior = t
    }
  }
}
print("Scheduled and manual flights, fade and three gift drops passed")

let olderPreferences =
  #"{"snow":0.48,"theme":"Holly","bulb":"globe","effect":"fade","brightness":0.55,"dockWidth":0.89}"#
defaults.set(Data(olderPreferences.utf8), forKey: "settings")
var upgraded = Settings.load(from: defaults)
assert(upgraded.theme == .holly && upgraded.pile == .medium && upgraded.dockWidth == 0.89)
for size in PileSize.allCases {
  upgraded.pileSize = size
  upgraded.save(to: defaults)
  assert(Settings.load(from: defaults) == upgraded)
}
defaults.removeObject(forKey: "settings")

for w in [132.0, 320, 768, 1280, 1680, 1952, 2560, 3840, 6016] {
  let profile = SnowProfile(width: w, treeX: w - 43)
  assert(profile.height(at: 0) == 0 && profile.height(at: w) == 0)
  for x in stride(from: 0.0, through: w, by: 0.5) {
    let top = profile.height(at: x)
    assert(profile.lip(at: x) >= 0 && profile.lip(at: x) <= profile.crest(at: x))
    assert(profile.crest(at: x) <= top && top * PileSize.deep.height < 35)
    if x > 23 && x < w - 123 { assert(top * PileSize.medium.height > 13) }
  }
  for offset in Delivery.offsets {
    assert(profile.lip(at: profile.treeX + offset) * PileSize.deep.height < 6)
  }
}
for amount in [0.01, 0.48, 1] {
  var coated = Drift(covered: true)
  assert(coated.coverage * PileSize.medium.height > 6)
  var previous = coated.coverage
  for _ in 0..<100 {
    coated.advance(by: 0.5, amount: amount, width: 1680)
    assert(coated.coverage >= previous && coated.coverage <= 1)
    previous = coated.coverage
  }
  coated.advance(by: 80 / amount, amount: amount, width: 1680)
  assert(coated.clearing == 0 && coated.coverage == 1)
  coated.advance(by: 32, amount: amount, width: 1680)
  assert(coated.coverage == 0 && coated.clearing == nil)
  coated.advance(by: 10, amount: amount, width: 1680)
  assert(coated.coverage > 0)
  coated.advance(by: 0, amount: 0, width: 1680)
  assert(coated.coverage == 0)
}
for t in stride(from: 0.0, to: 5, by: 0.01) {
  assert((0...3).contains(Delivery.landingOffset(t)))
  if t < Delivery.fall || t >= Delivery.fall + 0.32 { assert(Delivery.landingOffset(t) == 0) }
}
print("1.1 settings upgrade, bank profiles, regrowth, gift visibility and landing passed")
