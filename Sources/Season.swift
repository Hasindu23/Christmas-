import Foundation

enum Bulb: String, CaseIterable, Codable { case vintage, globe, fairy }
enum Effect: String, CaseIterable, Codable { case steady, twinkle, wave, fade }
enum Theme: String, CaseIterable, Codable {
  case classic = "Classic"
  case hearth = "Candlelight"
  case winter = "Frost"
  case sugar = "Sugarplum"
  case holly = "Holly"
  case aurora = "Aurora"

  var colors: [Int] {
    switch self {
    case .classic: return [0xff3939, 0xffb72d, 0x18d785, 0x468bff, 0xff698e]
    case .hearth: return [0xffae43, 0xffda88, 0xffbd58, 0xffedba, 0xffce76]
    case .winter: return [0x58caff, 0xbbefff, 0x6498ff, 0xdefaff, 0x93a8ff]
    case .sugar: return [0xff67aa, 0xb277ff, 0xffb1c6, 0x8d86ff, 0xff8c8c]
    case .holly: return [0xff363c, 0x1bce7b, 0xffda83, 0xe42343, 0x27b68c]
    case .aurora: return [0x41ffbb, 0x30ceef, 0x5976ff, 0xcb62ff, 0x48efde]
    }
  }
}

enum PileSize: String, Codable, CaseIterable {
  case low = "Low"
  case medium = "Medium"
  case deep = "Deep"

  var height: Double {
    switch self {
    case .low: return 13
    case .medium: return 19
    case .deep: return 25
    }
  }
}

// Profiles are in Dock-local points. Keep all undulations fixed in space as the
// bank grows, so they never ripple or shimmer between frames.
struct SnowProfile {
  let width: Double
  let treeX: Double

  func height(at x: Double) -> Double {
    let edge = max(0, min(1, x / 23, (width - x) / 23))
    let rounding = sqrt(edge * (2 - edge))
    let distance = max(0, min(1, (abs(x - treeX) - 24) / 56))
    let underTree = 0.38 + 0.62 * distance * distance * (3 - 2 * distance)
    let drifts =
      1 + 0.106 * sin(x / 49) + 0.082 * sin(x / 18 + 1.4)
      + 0.046 * cos(x / 9.2) + 0.024 * sin(x / 4.5 + 1)
    return rounding * drifts * underTree
  }

  func crest(at x: Double) -> Double {
    height(at: x) * (0.74 + 0.065 * sin(x / 24) + 0.045 * cos(x / 13))
  }

  func lip(at x: Double) -> Double {
    height(at: x) * (0.29 + 0.09 * cos(x / 34) + 0.045 * sin(x / 11))
  }
}

struct Settings: Codable, Equatable {
  var bulb = Bulb.vintage
  var theme = Theme.classic
  var effect = Effect.twinkle
  var brightness = 0.82
  var snow = 0.48
  // nil uses automatic placement and also decodes settings saved by 1.0.
  var dockWidth: Double?
  var pileSize: PileSize?
  var pile: PileSize { pileSize ?? .medium }

  static func load(from defaults: UserDefaults = .standard) -> Self {
    guard let data = defaults.data(forKey: "settings"),
      let saved = try? JSONDecoder().decode(Self.self, from: data)
    else { return Self() }
    return saved
  }
  func save(to defaults: UserDefaults = .standard) {
    defaults.set(try? JSONEncoder().encode(self), forKey: "settings")
  }
}

// All time values are seconds. The intensity floor prevents any on/off blinking.
extension Effect {
  func intensity(_ t: Double, index: Int) -> Double {
    let i = Double(index)
    let phase = t * .pi / 4
    switch self {
    case .steady: return 1
    case .twinkle:
      return 0.80 + 0.13 * sin(2 * phase + 2.4 * i) + 0.07 * sin(3 * phase + 1.7 * i)
    case .wave: return 0.8 + 0.2 * sin(2 * phase - 0.48 * i)
    case .fade: return 0.76 + 0.24 * cos(phase)
    }
  }
}

struct Drift {
  private(set) var depth = 0.0
  private(set) var clearing: Double?
  // Put a small cushion of snow on the Dock at launch. After a clearing
  // pass a fresh coat builds up quickly, then grows slowly to its full depth.
  private var fresh = false

  init(covered: Bool = false) { fresh = covered }

  var coverage: Double {
    let base = fresh ? 1.0 : 1 - exp(-depth * 52)
    return 0.34 * base + 0.66 * depth
  }
  mutating func shovel() {
    guard clearing == nil else { return }
    depth = max(0.65, depth)
    clearing = 0
  }

  mutating func advance(by seconds: Double, amount: Double, width: Double) {
    if amount <= 0 {
      self = Drift()
      return
    }
    if let x = clearing {
      let next = x + seconds * 56 / (width + 60)
      if next >= 1 { self = Drift() } else { clearing = next }
    } else {
      depth = min(1, depth + seconds * amount / 80)
      if depth == 1 { clearing = 0 }
    }
  }
}

struct Delivery {
  static let interval = 300.0
  static let duration = 14.0
  static let fall = 1.65
  static let offsets = [-22.0, 0.0, 22.0]

  private(set) var start: Double?
  private(set) var hasGifts = false
  private(set) var next: Double
  private var queued = false
  init(now: Double) { next = now + Self.interval }

  mutating func send(at now: Double) {
    if start == nil { start = now } else { queued = true }
  }
  mutating func tick(_ now: Double) {
    if let start, now - start >= Self.duration {
      self.start = nil
      hasGifts = true
      if queued {
        queued = false
        send(at: now)
      }
    }
    if now >= next {
      next = now + Self.interval
      send(at: now)
    }
  }
  static func sleighX(_ t: Double, width: Double) -> Double {
    -342 + (width + 382) * t / duration
  }
  static func release(_ i: Int, tree: Double, width: Double) -> Double {
    let arrival = (tree + 282) * duration / (width + 382)
    return min(duration - fall - 1.05, arrival - 0.52) + 0.34 * Double(i)
  }
  // The present settles on the snow with a single small bounce.
  static func landingOffset(_ elapsed: Double) -> Double {
    let u = (elapsed - fall) / 0.32
    return u > 0 && u < 1 ? 12 * u * (1 - u) : 0
  }
  static func oldOpacity(_ t: Double) -> Double { max(0, 1 - t / 1.4) }
}
