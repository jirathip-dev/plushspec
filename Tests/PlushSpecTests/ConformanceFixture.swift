import Foundation
import PlushSpec
import XCTest

internal struct ConformanceFixture: Decodable {
  internal let schemaVersion: Int
  internal let tolerance: Float
  internal let primitives: [PrimitiveCase]
  internal let smin: [SminCase]
  internal let plushEval: PlushEvalSuite
  internal let lighting: [LightingCase]
  internal let gait: [GaitCase]

  private enum CodingKeys: String, CodingKey {
    case tolerance, primitives, smin, lighting, gait
    case schemaVersion = "schema_version"
    case plushEval = "plush_eval"
  }

  internal struct PrimitiveCase: Decodable {
    internal let name: String
    internal let primitive: PlushPrimitive
    internal let point: [Float]
    internal let expectedDistance: Float

    private enum CodingKeys: String, CodingKey {
      case name, point
      case primitive = "shape"
      case expectedDistance = "expected_distance"
    }
  }

  internal struct SminCase: Decodable {
    internal let a: Float
    internal let b: Float
    internal let k: Float
    internal let expected: Float
  }

  internal struct PlushEvalSuite: Decodable {
    internal let plushID: String
    internal let cases: [PointCase]

    private enum CodingKeys: String, CodingKey {
      case cases
      case plushID = "plush_id"
    }
  }

  internal struct PointCase: Decodable {
    internal let point: [Float]
    internal let expectedDistance: Float

    private enum CodingKeys: String, CodingKey {
      case point
      case expectedDistance = "expected_distance"
    }
  }

  internal struct LightingCase: Decodable {
    internal let name: String
    internal let normal: [Float]
    internal let lightDir: [Float]
    internal let viewDir: [Float]
    internal let albedoLinear: [Float]
    internal let keyColor: [Float]
    internal let ambientColor: [Float]
    internal let rimColor: [Float]
    internal let wrap: Float
    internal let rimStrength: Float
    internal let fuzz: Float
    internal let ao: Float
    internal let expectedLinear: [Float]
    internal let expectedSRGB: [Float]

    private enum CodingKeys: String, CodingKey {
      case name, normal, wrap, fuzz, ao
      case lightDir = "light_dir"
      case viewDir = "view_dir"
      case albedoLinear = "albedo_linear"
      case keyColor = "key_color"
      case ambientColor = "ambient_color"
      case rimColor = "rim_color"
      case rimStrength = "rim_strength"
      case expectedLinear = "expected_linear"
      case expectedSRGB = "expected_srgb"
    }
  }

  internal struct GaitCase: Decodable {
    internal let name: String
    internal let plushID: String
    internal let phase: Float
    internal let speed: Float
    internal let expected: ExpectedPose

    private enum CodingKeys: String, CodingKey {
      case name, phase, speed, expected
      case plushID = "plush_id"
    }

    internal struct ExpectedPose: Decodable {
      internal let footLZ: Float
      internal let footRZ: Float
      internal let footLY: Float
      internal let footRY: Float
      internal let pelvisYOffset: Float
      internal let torsoRoll: Float
      internal let armLSwing: Float
      internal let armRSwing: Float
      internal let earBounce: Float
      internal let tailYaw: Float

      private enum CodingKeys: String, CodingKey {
        case footLZ = "foot_l_z"
        case footRZ = "foot_r_z"
        case footLY = "foot_l_y"
        case footRY = "foot_r_y"
        case pelvisYOffset = "pelvis_y_offset"
        case torsoRoll = "torso_roll"
        case armLSwing = "arm_l_swing"
        case armRSwing = "arm_r_swing"
        case earBounce = "ear_bounce"
        case tailYaw = "tail_yaw"
      }
    }
  }
}

extension XCTestCase {
  internal func vec(_ arr: [Float]) -> Vec3 {
    Vec3(arr[0], arr[1], arr[2])
  }

  internal func loadFixture() throws -> ConformanceFixture {
    let root = try PlushCatalog.bundledSpecRoot()
    let url = root.appendingPathComponent("fixtures/sdf-conformance-v1.json")
    let data = try Data(contentsOf: url)
    return try JSONDecoder().decode(ConformanceFixture.self, from: data)
  }

  internal func loadNeutralPlush() throws -> PlushSpec {
    let root = try PlushCatalog.bundledSpecRoot()
    return try PlushCatalog.loadPlush(
      at: root.appendingPathComponent("fixtures/neutral-plush.plush.json"))
  }

  internal func loadNeutralOutfitRaw() throws -> String {
    let url = try PlushCatalog.bundledSpecRoot().appendingPathComponent(
      "fixtures/neutral-outfit.outfit.json")
    return try String(contentsOf: url, encoding: .utf8)
  }
}
