import Foundation

public enum FootwearStyle: String, Codable, Equatable, Sendable {
  case barefoot
  case climbingShoes

  public var shaderCode: Float {
    switch self {
    case .barefoot: return 0
    case .climbingShoes: return 1
    }
  }
}

public struct PlushAccessories: Codable, Equatable, Sendable {
  public internal(set) var footwear: FootwearStyle
  public let crownTuft: Bool
  public let heartMuzzle: Bool
  /// 0...1: chalk dust on the hands. Optional in JSON; defaults to 0.
  public internal(set) var chalkDust: Float
  /// A chalk bucket on the ground by the right foot. Optional in JSON; defaults to false.
  public internal(set) var chalkBucket: Bool

  private enum CodingKeys: String, CodingKey {
    case footwear
    case crownTuft = "crown_tuft"
    case heartMuzzle = "heart_muzzle"
    case chalkDust = "chalk_dust"
    case chalkBucket = "chalk_bucket"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.footwear = try c.decode(FootwearStyle.self, forKey: .footwear)
    self.crownTuft = try c.decode(Bool.self, forKey: .crownTuft)
    self.heartMuzzle = try c.decode(Bool.self, forKey: .heartMuzzle)
    self.chalkDust = try c.decodeIfPresent(Float.self, forKey: .chalkDust) ?? 0
    self.chalkBucket = try c.decodeIfPresent(Bool.self, forKey: .chalkBucket) ?? false
  }
}

public struct PlushVoiceProfile: Codable, Equatable, Sendable {
  public let animalesePitchHz: Double
  public let defaultKokoroVoice: String

  private enum CodingKeys: String, CodingKey {
    case animalesePitchHz = "animalese_pitch_hz"
    case defaultKokoroVoice = "default_kokoro_voice"
  }
}

public enum PrimitiveKind: String, Codable, Equatable, Sendable {
  case sphere
  case ellipsoid
  case roundBox
  case capsule
  case roundCone
  case cylinder
}

public struct PlushPrimitive: Codable, Equatable, Sendable {
  public let id: String
  public let kind: PrimitiveKind
  public let center: [Float]?
  public let radii: [Float]?
  public let halfExtents: [Float]?
  public let a: [Float]?
  public let b: [Float]?
  public let r: Float?
  public let r1: Float?
  public let r2: Float?
  public let h: Float?
  public let sminK: Float
  public let material: String

  private enum CodingKeys: String, CodingKey {
    case id, kind, center, radii, a, b, r, r1, r2, h, material
    case halfExtents = "half_extents"
    case sminK = "smin_k"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.id = try c.decode(String.self, forKey: .id)
    self.kind = try c.decode(PrimitiveKind.self, forKey: .kind)
    self.center = try decodeOptionalFixedFloatArray(from: c, forKey: .center, count: 3)
    self.radii = try decodeOptionalFixedFloatArray(from: c, forKey: .radii, count: 3)
    self.halfExtents = try decodeOptionalFixedFloatArray(from: c, forKey: .halfExtents, count: 3)
    self.a = try decodeOptionalFixedFloatArray(from: c, forKey: .a, count: 3)
    self.b = try decodeOptionalFixedFloatArray(from: c, forKey: .b, count: 3)
    self.r = try c.decodeIfPresent(Float.self, forKey: .r)
    self.r1 = try c.decodeIfPresent(Float.self, forKey: .r1)
    self.r2 = try c.decodeIfPresent(Float.self, forKey: .r2)
    self.h = try c.decodeIfPresent(Float.self, forKey: .h)
    self.sminK = try c.decode(Float.self, forKey: .sminK)
    self.material = try c.decode(String.self, forKey: .material)
    try validate()
  }

  public func validate() throws {
    func require(_ present: Bool, _ field: String) throws {
      guard present else {
        throw PlushSpecError.missingPrimitiveField(id: id, field: field)
      }
    }
    switch kind {
    case .sphere:
      try require(center != nil, "center")
      try require(r != nil, "r")
    case .ellipsoid:
      try require(center != nil, "center")
      try require(radii != nil, "radii")
    case .roundBox:
      try require(center != nil, "center")
      try require(halfExtents != nil, "half_extents")
      try require(r != nil, "r")
    case .capsule:
      try require(a != nil, "a")
      try require(b != nil, "b")
      try require(r != nil, "r")
    case .roundCone:
      try require(a != nil, "a")
      try require(b != nil, "b")
      try require(r1 != nil, "r1")
      try require(r2 != nil, "r2")
    case .cylinder:
      try require(center != nil, "center")
      try require(r != nil, "r")
      try require(h != nil, "h")
    }
  }
}
