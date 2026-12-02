import Foundation

public enum PlushMood: String, CaseIterable, Codable, Sendable {
  case cozy
  case happy
  case curious
  case sleepy
  case surprised

  public var shaderCode: Float {
    switch self {
    case .cozy: return 0
    case .happy: return 1
    case .curious: return 2
    case .sleepy: return 3
    case .surprised: return 4
    }
  }
}

public struct PlushPalette: Codable, Equatable, Sendable {
  public let fur: [Float]
  public let belly: [Float]
  public let innerEar: [Float]
  public let muzzle: [Float]
  public let pawPad: [Float]
  public let blush: [Float]
  public let stitch: [Float]
  public internal(set) var shoeUpper: [Float]
  public internal(set) var shoeSole: [Float]
  /// Shoe strap and heel loop. Optional in JSON; renderers fall back to `shoe_upper`.
  public internal(set) var shoeAccent: [Float]?

  private enum CodingKeys: String, CodingKey {
    case fur, belly, muzzle, blush, stitch
    case innerEar = "inner_ear"
    case pawPad = "paw_pad"
    case shoeUpper = "shoe_upper"
    case shoeSole = "shoe_sole"
    case shoeAccent = "shoe_accent"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.fur = try decodeFixedFloatArray(from: c, forKey: .fur, count: 3)
    self.belly = try decodeFixedFloatArray(from: c, forKey: .belly, count: 3)
    self.innerEar = try decodeFixedFloatArray(from: c, forKey: .innerEar, count: 3)
    self.muzzle = try decodeFixedFloatArray(from: c, forKey: .muzzle, count: 3)
    self.pawPad = try decodeFixedFloatArray(from: c, forKey: .pawPad, count: 3)
    self.blush = try decodeFixedFloatArray(from: c, forKey: .blush, count: 3)
    self.stitch = try decodeFixedFloatArray(from: c, forKey: .stitch, count: 3)
    self.shoeUpper = try decodeFixedFloatArray(from: c, forKey: .shoeUpper, count: 3)
    self.shoeSole = try decodeFixedFloatArray(from: c, forKey: .shoeSole, count: 3)
    self.shoeAccent = try decodeOptionalFixedFloatArray(from: c, forKey: .shoeAccent, count: 3)
  }
}

public struct PlushProportions: Codable, Equatable, Sendable {
  public let bodyScale: [Float]
  public let headScale: [Float]
  public let furAmplitude: Float
  public let wrapDiffuse: Float
  public let rimStrength: Float

  private enum CodingKeys: String, CodingKey {
    case bodyScale = "body_scale"
    case headScale = "head_scale"
    case furAmplitude = "fur_amplitude"
    case wrapDiffuse = "wrap_diffuse"
    case rimStrength = "rim_strength"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.bodyScale = try decodeFixedFloatArray(from: c, forKey: .bodyScale, count: 3)
    self.headScale = try decodeFixedFloatArray(from: c, forKey: .headScale, count: 3)
    self.furAmplitude = try c.decode(Float.self, forKey: .furAmplitude)
    self.wrapDiffuse = try c.decode(Float.self, forKey: .wrapDiffuse)
    self.rimStrength = try c.decode(Float.self, forKey: .rimStrength)
  }
}

public enum EarStyle: String, Codable, Equatable, Sendable {
  case leaf
  case lop
  case fox

  public var shaderCode: Float {
    switch self {
    case .leaf: return 0
    case .lop: return 1
    case .fox: return 2
    }
  }
}

public struct PlushEars: Codable, Equatable, Sendable {
  public let style: EarStyle
  public let anchor: [Float]
  public let radii: [Float]
  public let droop: Float

  private enum CodingKeys: String, CodingKey {
    case style, anchor, radii, droop
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.style = try c.decode(EarStyle.self, forKey: .style)
    self.anchor = try decodeFixedFloatArray(from: c, forKey: .anchor, count: 3)
    self.radii = try decodeFixedFloatArray(from: c, forKey: .radii, count: 3)
    self.droop = try c.decode(Float.self, forKey: .droop)
  }
}

public enum TailStyle: String, Codable, Equatable, Sendable {
  case kangaroo
  case pom
  case fluffy

  public var shaderCode: Float {
    switch self {
    case .kangaroo: return 0
    case .pom: return 1
    case .fluffy: return 2
    }
  }
}

public struct PlushTail: Codable, Equatable, Sendable {
  public let style: TailStyle
  public let anchor: [Float]
  public let mid: [Float]
  public let tip: [Float]
  public let radii: [Float]

  private enum CodingKeys: String, CodingKey {
    case style, anchor, mid, tip, radii
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.style = try c.decode(TailStyle.self, forKey: .style)
    self.anchor = try decodeFixedFloatArray(from: c, forKey: .anchor, count: 3)
    self.mid = try decodeFixedFloatArray(from: c, forKey: .mid, count: 3)
    self.tip = try decodeFixedFloatArray(from: c, forKey: .tip, count: 3)
    self.radii = try decodeFixedFloatArray(from: c, forKey: .radii, count: 3)
  }
}
