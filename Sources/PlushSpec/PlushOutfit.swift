import Foundation

/// Wearables for any plush (BODY.md §5): its own body fragment, shoe colours and chalk.
///
/// It never sets a body colour, a rig offset or a voice; unknown keys are refused.
public struct PlushOutfit: Decodable, Equatable, Identifiable, Sendable {
  public static let supportedSchemaVersion = 2

  public let schemaVersion: Int
  public let id: String
  public let displayName: String
  public let palette: Palette
  public let chalk: Float?
  public let body: PlushBody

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
    case id, palette, chalk, body
    case schemaVersion = "schema_version"
    case displayName = "display_name"
  }

  public init(from decoder: Decoder) throws {
    try rejectUnknownKeys(in: decoder, allowed: CodingKeys.allCases.map(\.rawValue))
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
    self.id = try c.decode(String.self, forKey: .id)
    self.displayName = try c.decode(String.self, forKey: .displayName)
    self.palette = try c.decode(Palette.self, forKey: .palette)
    self.chalk = try c.decodeIfPresent(Float.self, forKey: .chalk)
    self.body = try c.decode(PlushBody.self, forKey: .body)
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
  /// The same plush wearing `outfit`: its body fragment layered on, its shoe colours and chalk.
  public func wearing(_ outfit: PlushOutfit) -> PlushSpec {
    var dressed = self
    dressed.body = body.merged(with: outfit.body)
    if let chalk = outfit.chalk { dressed.chalk = chalk }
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
