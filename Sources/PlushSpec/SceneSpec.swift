import Foundation

public enum SceneBackdrop: String, Codable, Equatable, Sendable {
  case room
  case outdoor
  case studio

  public var shaderCode: Float {
    switch self {
    case .room: return 0
    case .outdoor: return 1
    case .studio: return 2
    }
  }
}

public struct SceneCameraSpec: Codable, Equatable, Sendable {
  public let target: [Float]
  public let distance: Float
  public let height: Float
  public let focalLength: Float

  private enum CodingKeys: String, CodingKey {
    case target, distance, height
    case focalLength = "focal_length"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.target = try decodeFixedFloatArray(from: c, forKey: .target, count: 3)
    self.distance = try c.decode(Float.self, forKey: .distance)
    self.height = try c.decode(Float.self, forKey: .height)
    self.focalLength = try c.decode(Float.self, forKey: .focalLength)
  }
}

public struct SceneLightingSpec: Codable, Equatable, Sendable {
  public let keyDir: [Float]
  public let accentPos: [Float]
  public let accentColor: [Float]
  public let dayKey: [Float]
  public let duskKey: [Float]
  public let nightKey: [Float]
  public let dayAmbient: [Float]
  public let duskAmbient: [Float]
  public let nightAmbient: [Float]

  private enum CodingKeys: String, CodingKey {
    case keyDir = "key_dir"
    case accentPos = "accent_pos"
    case accentColor = "accent_color"
    case dayKey = "day_key"
    case duskKey = "dusk_key"
    case nightKey = "night_key"
    case dayAmbient = "day_ambient"
    case duskAmbient = "dusk_ambient"
    case nightAmbient = "night_ambient"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.keyDir = try decodeFixedFloatArray(from: c, forKey: .keyDir, count: 3)
    self.accentPos = try decodeFixedFloatArray(from: c, forKey: .accentPos, count: 3)
    self.accentColor = try decodeFixedFloatArray(from: c, forKey: .accentColor, count: 3)
    self.dayKey = try decodeFixedFloatArray(from: c, forKey: .dayKey, count: 3)
    self.duskKey = try decodeFixedFloatArray(from: c, forKey: .duskKey, count: 3)
    self.nightKey = try decodeFixedFloatArray(from: c, forKey: .nightKey, count: 3)
    self.dayAmbient = try decodeFixedFloatArray(from: c, forKey: .dayAmbient, count: 3)
    self.duskAmbient = try decodeFixedFloatArray(from: c, forKey: .duskAmbient, count: 3)
    self.nightAmbient = try decodeFixedFloatArray(from: c, forKey: .nightAmbient, count: 3)
  }
}

public struct SceneWaypoint: Codable, Equatable, Sendable {
  public let posXZ: [Float]
  public let yaw: Float

  private enum CodingKeys: String, CodingKey {
    case posXZ = "pos_xz"
    case yaw
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    self.posXZ = try decodeFixedFloatArray(from: c, forKey: .posXZ, count: 2)
    self.yaw = try c.decode(Float.self, forKey: .yaw)
  }
}

/// Versioned scene configuration shared across plush renderers.
public struct SceneSpec: Codable, Equatable, Identifiable, Sendable {
  public static let supportedSchemaVersion = 1

  public let schemaVersion: Int
  public let id: String
  public let displayName: String
  public let backdrop: SceneBackdrop
  public let camera: SceneCameraSpec
  public let lighting: SceneLightingSpec
  public let waypoints: [SceneWaypoint]

  private enum CodingKeys: String, CodingKey {
    case id, backdrop, camera, lighting, waypoints
    case schemaVersion = "schema_version"
    case displayName = "display_name"
  }

  public static func decode(from data: Data) throws -> SceneSpec {
    let header = try JSONDecoder().decode(SchemaVersionHeader.self, from: data)
    guard header.schemaVersion == supportedSchemaVersion else {
      throw PlushSpecError.unsupportedSchemaVersion(header.schemaVersion)
    }
    return try JSONDecoder().decode(SceneSpec.self, from: data)
  }
}
