import Foundation

public enum PlushSpecError: Error, Equatable, Sendable {
  case unsupportedSchemaVersion(Int)
  case missingResource(String)
  case missingPrimitiveField(id: String, field: String)
}

internal struct SchemaVersionHeader: Decodable {
  internal let schemaVersion: Int

  private enum CodingKeys: String, CodingKey {
    case schemaVersion = "schema_version"
  }

  internal init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    let version = try c.decode(Int.self, forKey: .schemaVersion)
    guard version >= 0 else {
      throw DecodingError.dataCorruptedError(
        forKey: .schemaVersion, in: c, debugDescription: "schema_version must be >= 0")
    }
    self.schemaVersion = version
  }
}

internal func decodeFixedFloatArray<K: CodingKey>(
  from container: KeyedDecodingContainer<K>,
  forKey key: K,
  count expected: Int
) throws -> [Float] {
  let values = try container.decode([Float].self, forKey: key)
  guard values.count == expected else {
    throw DecodingError.dataCorruptedError(
      forKey: key,
      in: container,
      debugDescription: "Expected array of length \(expected), got \(values.count)"
    )
  }
  return values
}

internal func decodeOptionalFixedFloatArray<K: CodingKey>(
  from container: KeyedDecodingContainer<K>,
  forKey key: K,
  count expected: Int
) throws -> [Float]? {
  guard let values = try container.decodeIfPresent([Float].self, forKey: key) else {
    return nil
  }
  guard values.count == expected else {
    throw DecodingError.dataCorruptedError(
      forKey: key,
      in: container,
      debugDescription: "Expected array of length \(expected), got \(values.count)"
    )
  }
  return values
}

/// A plush character's recipe, schema v2: colours, lighting, voice, gait, rig and body (BODY.md).
public struct PlushSpec: Codable, Equatable, Identifiable, Sendable {
  public static let supportedSchemaVersion = 2

  public let schemaVersion: Int
  public let id: String
  public let displayName: String
  public let species: String
  public let tagline: String
  public internal(set) var palette: PlushPalette
  public let proportions: PlushProportions
  public let voice: PlushVoiceProfile
  public let gait: PlushGait
  public let rig: PlushRigSpec
  public internal(set) var body: PlushBody
  public internal(set) var chalk: Float = 0

  private enum CodingKeys: String, CodingKey {
    case id, species, tagline, palette, proportions, voice, gait, rig, body
    case schemaVersion = "schema_version"
    case displayName = "display_name"
  }

  public static func decode(from data: Data) throws -> PlushSpec {
    let header = try JSONDecoder().decode(SchemaVersionHeader.self, from: data)
    guard header.schemaVersion == supportedSchemaVersion else {
      throw PlushSpecError.unsupportedSchemaVersion(header.schemaVersion)
    }
    let spec = try JSONDecoder().decode(PlushSpec.self, from: data)
    _ = try spec.resolvedBody()
    return spec
  }

  /// The body with every name expanded, parsed and typed.
  public func resolvedBody() throws -> ResolvedBody { try ResolvedBody(body) }
}
