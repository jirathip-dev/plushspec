import Foundation
import PlushSpec
import XCTest

internal struct BodyFixture: Decodable {
  internal let schemaVersion: Int
  internal let tolerance: Float
  internal let noiseTolerance: Float
  internal let skeleton: [SkeletonCase]
  internal let cases: [SampleCase]
  internal let noise: [NoiseCase]

  private enum CodingKeys: String, CodingKey {
    case tolerance, skeleton, cases, noise
    case schemaVersion = "schema_version"
    case noiseTolerance = "noise_tolerance"
  }

  internal struct SkeletonCase: Decodable {
    internal let pose: String
    internal let yaw: Float
    internal let pitch: Float
    internal let expected: [String: Joint]
  }

  internal enum Joint: Decodable {
    case point([Float])
    case points([[Float]])
    case count(Int)

    internal init(from decoder: Decoder) throws {
      let c = try decoder.singleValueContainer()
      if let n = try? c.decode(Int.self) {
        self = .count(n)
      } else if let p = try? c.decode([Float].self) {
        self = .point(p)
      } else {
        self = .points(try c.decode([[Float]].self))
      }
    }
  }

  internal struct SampleCase: Decodable {
    internal let name: String
    internal let pose: String
    internal let yaw: Float
    internal let pitch: Float
    internal let outfit: Bool
    internal let channels: [String: Float]
    internal let pokeAt: [Float]
    internal let look: [Float]
    internal let point: [Float]
    internal let expected: Expected

    private enum CodingKeys: String, CodingKey {
      case name, pose, yaw, pitch, outfit, channels, look, point, expected
      case pokeAt = "poke_at"
    }
  }

  internal struct Expected: Decodable {
    internal let distance: Float
    internal let part: String?
    internal let surface: Surface
  }

  internal struct Surface: Decodable {
    internal let alb: [Float]
    internal let spec: Float
    internal let gloss: Float
    internal let wrap: Float
    internal let sheen: Float
    internal let emit: [Float]
  }

  internal struct NoiseCase: Decodable {
    internal let point: [Float]
    internal let vnoise: Float
    internal let worley: Float
    internal let sherpa: Float
    internal let sherpaClump: Float

    private enum CodingKeys: String, CodingKey {
      case point, vnoise, worley, sherpa
      case sherpaClump = "sherpa_clump"
    }
  }
}

extension XCTestCase {
  internal func fixtureURL(_ name: String) throws -> URL {
    try PlushCatalog.bundledSpecRoot().appendingPathComponent("fixtures/\(name)")
  }

  internal func loadBodyFixture() throws -> BodyFixture {
    let data = try Data(contentsOf: try fixtureURL("body-conformance-v2.json"))
    return try JSONDecoder().decode(BodyFixture.self, from: data)
  }

  internal func loadNeutralOutfit() throws -> PlushOutfit {
    try PlushCatalog.loadOutfit(at: try fixtureURL("neutral-outfit.outfit.json"))
  }

  internal func loadNeutralPoses() throws -> [String: PlushRigPose] {
    try PlushRigPose.library(from: Data(contentsOf: try fixtureURL("neutral-poses.poses.json")))
  }

  internal func simd3(_ a: [Float]) -> SIMD3<Float> { SIMD3(a[0], a[1], a[2]) }

  internal func assertClose(
    _ actual: Float, _ expected: Float, _ tol: Float, _ label: String,
    file: StaticString = #filePath, line: UInt = #line
  ) {
    let bound = tol * max(1, abs(expected))
    XCTAssertEqual(actual, expected, accuracy: bound, label, file: file, line: line)
  }

  internal func assertClose(
    _ actual: SIMD3<Float>, _ expected: [Float], _ tol: Float, _ label: String,
    file: StaticString = #filePath, line: UInt = #line
  ) {
    for i in 0..<3 {
      assertClose(actual[i], expected[i], tol, "\(label)[\(i)]", file: file, line: line)
    }
  }
}
