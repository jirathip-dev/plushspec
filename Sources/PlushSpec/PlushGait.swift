import Foundation

/// Canonical bipedal joint anchors shared by every plush species.
public struct PlushSkeleton: Codable, Equatable, Sendable {
  public let pelvisY: Float
  public let torsoTopY: Float
  public let headY: Float
  public let shoulderX: Float
  public let hipX: Float
  public let tailBaseZ: Float

  private enum CodingKeys: String, CodingKey {
    case pelvisY = "pelvis_y"
    case torsoTopY = "torso_top_y"
    case headY = "head_y"
    case shoulderX = "shoulder_x"
    case hipX = "hip_x"
    case tailBaseZ = "tail_base_z"
  }
}

/// Per-plush procedural locomotion tuning applied on top of the shared rig.
public struct PlushGait: Codable, Equatable, Sendable {
  public let strideLength: Float
  public let stepHeight: Float
  public let hopBias: Float
  public let bodyBob: Float
  public let armSwing: Float
  public let earBounce: Float
  public let tailSway: Float

  private enum CodingKeys: String, CodingKey {
    case strideLength = "stride_length"
    case stepHeight = "step_height"
    case hopBias = "hop_bias"
    case bodyBob = "body_bob"
    case armSwing = "arm_swing"
    case earBounce = "ear_bounce"
    case tailSway = "tail_sway"
  }
}

/// Evaluated procedural locomotion frame for the canonical plush skeleton.
public struct PlushGaitPose: Equatable, Sendable {
  public let footLZ: Float
  public let footRZ: Float
  public let footLY: Float
  public let footRY: Float
  public let pelvisYOffset: Float
  public let torsoRoll: Float
  public let armLSwing: Float
  public let armRSwing: Float
  public let earBounce: Float
  public let tailYaw: Float
}

/// Shared procedural locomotion solver matching `spec/MATH.md` section 5 and the Rust `plushspec` crate's `sample_gait`.
public enum PlushGaitSolver {
  public static func sample(gait: PlushGait, phase: Float, speed: Float) -> PlushGaitPose {
    let s = min(max(speed, 0.0), 1.0)
    let sinP = sin(phase)
    let cosP = cos(phase)
    let hopWave = abs(sinP)

    let footLZ = gait.strideLength * sinP * s
    let footRZ = -footLZ
    let footLY = gait.stepHeight * max(0.0, cosP) * s
    let footRY = gait.stepHeight * max(0.0, -cosP) * s
    let pelvisYOffset =
      (gait.bodyBob * (1.0 - gait.hopBias) * abs(sinP)
        + gait.bodyBob * gait.hopBias * hopWave * hopWave) * s
    let torsoRoll: Float = 0.085 * sinP * s
    let armLSwing = -gait.armSwing * sinP * s
    let armRSwing = gait.armSwing * sinP * s
    let earBounce = gait.earBounce * sin(phase * 2.0 - 0.45) * s
    let tailYaw = gait.tailSway * cosP * s

    return PlushGaitPose(
      footLZ: footLZ,
      footRZ: footRZ,
      footLY: footLY,
      footRY: footRY,
      pelvisYOffset: pelvisYOffset,
      torsoRoll: torsoRoll,
      armLSwing: armLSwing,
      armRSwing: armRSwing,
      earBounce: earBounce,
      tailYaw: tailYaw
    )
  }
}
