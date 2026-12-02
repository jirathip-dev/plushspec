import Foundation

/// An outfit adds wearable extras to any plush without touching its body.
///
/// It may set footwear, chalk and the shoe colours, and nothing else, so polishing
/// a base plush improves every outfit that plush wears. Unknown keys are refused, so a
/// body field put in an outfit fails loudly instead of being ignored.
public struct PlushOutfit: Decodable, Equatable, Identifiable, Sendable {
  public static let supportedSchemaVersion = 1

  public let schemaVersion: Int
  public let id: String
  public let displayName: String
  public let accessories: Accessories
  public let palette: Palette

  public struct Accessories: Decodable, Equatable, Sendable {
    public let footwear: FootwearStyle?
    public let chalkDust: Float?
    public let chalkBucket: Bool?

    private enum CodingKeys: String, CodingKey, CaseIterable {
      case footwear
      case chalkDust = "chalk_dust"
      case chalkBucket = "chalk_bucket"
    }

    public init(from decoder: Decoder) throws {
      try rejectUnknownKeys(in: decoder, allowed: CodingKeys.allCases.map(\.rawValue))
      let c = try decoder.container(keyedBy: CodingKeys.self)
      self.footwear = try c.decodeIfPresent(FootwearStyle.self, forKey: .footwear)
      self.chalkDust = try c.decodeIfPresent(Float.self, forKey: .chalkDust)
      self.chalkBucket = try c.decodeIfPresent(Bool.self, forKey: .chalkBucket)
    }
  }

  public struct Palette: Decodable, Equatable, Sendable {
    public let shoeUpper: [Float]?
    public let shoeSole: [Float]?
    public let shoeAccent: [Float]?

    private enum CodingKeys: String, CodingKey, CaseIterable {
      case shoeUpper = "shoe_upper"
      case shoeSole = "shoe_sole"
      case shoeAccent = "shoe_accent"
    }

    public init(from decoder: Decoder) throws {
      try rejectUnknownKeys(in: decoder, allowed: CodingKeys.allCases.map(\.rawValue))
      let c = try decoder.container(keyedBy: CodingKeys.self)
      self.shoeUpper = try decodeOptionalFixedFloatArray(from: c, forKey: .shoeUpper, count: 3)
      self.shoeSole = try decodeOptionalFixedFloatArray(from: c, forKey: .shoeSole, count: 3)
      self.shoeAccent = try decodeOptionalFixedFloatArray(from: c, forKey: .shoeAccent, count: 3)
    }
  }

  private enum CodingKeys: String, CodingKey, CaseIterable {
    case id, accessories, palette
    case schemaVersion = "schema_version"
    case displayName = "display_name"
  }

  public init(from decoder: Decoder) throws {
    try rejectUnknownKeys(in: decoder, allowed: CodingKeys.allCases.map(\.rawValue))
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
    self.id = try c.decode(String.self, forKey: .id)
    self.displayName = try c.decode(String.self, forKey: .displayName)
    self.accessories = try c.decode(Accessories.self, forKey: .accessories)
    self.palette = try c.decode(Palette.self, forKey: .palette)
  }

  public static func decode(from data: Data) throws -> PlushOutfit {
    let header = try JSONDecoder().decode(SchemaVersionHeader.self, from: data)
    guard header.schemaVersion == supportedSchemaVersion else {
      throw PlushSpecError.unsupportedSchemaVersion(header.schemaVersion)
    }
    return try JSONDecoder().decode(PlushOutfit.self, from: data)
  }
}

extension PlushSpec {
  /// The same plush wearing `outfit`: fields the outfit sets win, everything else is the base.
  public func wearing(_ outfit: PlushOutfit) -> PlushSpec {
    var dressed = self
    if let footwear = outfit.accessories.footwear { dressed.accessories.footwear = footwear }
    if let chalkDust = outfit.accessories.chalkDust { dressed.accessories.chalkDust = chalkDust }
    if let chalkBucket = outfit.accessories.chalkBucket {
      dressed.accessories.chalkBucket = chalkBucket
    }
    if let shoeUpper = outfit.palette.shoeUpper { dressed.palette.shoeUpper = shoeUpper }
    if let shoeSole = outfit.palette.shoeSole { dressed.palette.shoeSole = shoeSole }
    if let shoeAccent = outfit.palette.shoeAccent { dressed.palette.shoeAccent = shoeAccent }
    return dressed
  }
}

private struct AnyCodingKey: CodingKey {
  internal let stringValue: String
  internal let intValue: Int? = nil
  internal init?(stringValue: String) { self.stringValue = stringValue }
  internal init?(intValue: Int) { nil }
}

private func rejectUnknownKeys(in decoder: Decoder, allowed: [String]) throws {
  let c = try decoder.container(keyedBy: AnyCodingKey.self)
  if let unknown = c.allKeys.first(where: { !allowed.contains($0.stringValue) }) {
    throw DecodingError.dataCorruptedError(
      forKey: unknown, in: c,
      debugDescription: "An outfit may not set `\(unknown.stringValue)`")
  }
}
