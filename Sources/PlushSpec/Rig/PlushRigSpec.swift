import Foundation

/// A recipe's rig: the skeleton's rest offsets and its named marks (BODY.md §1).
public struct PlushRigSpec: Codable, Equatable, Sendable {
  public let hips: [Float]
  public let head: [Float]
  public let shoulder: [Float]
  public let upperArm: Float
  public let forearm: Float
  public let armRoot: [Float]
  public let hipJoint: [Float]
  public let knee: [Float]
  public let ankle: [Float]
  public let tailRoot: [Float]
  public let tail: [[Float]]
  public let lie: PlushRigLie
  public let marks: [String: PlushRigMark]
  public let bound: [String]

  private enum CodingKeys: String, CodingKey {
    case hips, head, shoulder, forearm, knee, ankle, tail, lie, marks, bound
    case upperArm = "upper_arm"
    case armRoot = "arm_root"
    case hipJoint = "hip_joint"
    case tailRoot = "tail_root"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    hips = try decodeFixedFloatArray(from: c, forKey: .hips, count: 3)
    head = try decodeFixedFloatArray(from: c, forKey: .head, count: 3)
    shoulder = try decodeFixedFloatArray(from: c, forKey: .shoulder, count: 3)
    upperArm = try c.decode(Float.self, forKey: .upperArm)
    forearm = try c.decode(Float.self, forKey: .forearm)
    armRoot = try decodeFixedFloatArray(from: c, forKey: .armRoot, count: 3)
    hipJoint = try decodeFixedFloatArray(from: c, forKey: .hipJoint, count: 3)
    knee = try decodeFixedFloatArray(from: c, forKey: .knee, count: 3)
    ankle = try decodeFixedFloatArray(from: c, forKey: .ankle, count: 3)
    tailRoot = try decodeFixedFloatArray(from: c, forKey: .tailRoot, count: 3)
    tail = try c.decode([[Float]].self, forKey: .tail)
    guard tail.count == 4, tail.allSatisfy({ $0.count == 4 }) else {
      throw DecodingError.dataCorruptedError(
        forKey: .tail, in: c, debugDescription: "the tail is four points of x, y, z, radius")
    }
    lie = try c.decode(PlushRigLie.self, forKey: .lie)
    marks = try c.decodeIfPresent([String: PlushRigMark].self, forKey: .marks) ?? [:]
    bound = try c.decodeIfPresent([String].self, forKey: .bound) ?? []
  }
}

/// Where a lying pose puts the figure.
public struct PlushRigLie: Codable, Equatable, Sendable {
  public let offset: [Float]
  public let roll: Float
}

/// Named points on a bone, for framing and bounds; `scale` multiplies each point first.
public struct PlushRigMark: Codable, Equatable, Sendable {
  public let bone: String
  public let points: [[Float]]
  public let scale: Float?
  public let directions: [[Float]]?
  public let radii: [Float]?
}
