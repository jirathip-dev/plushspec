import Foundation
import simd

/// A posed skeleton in the plush's own space (BODY.md §1); sided arrays are `[L, R]`.
public struct PlushRigSkeleton: Sendable {
  public var hips = PlushFrame()
  public var head = PlushFrame()
  public var arm = [PlushFrame(), PlushFrame()]
  public var fore = [PlushFrame(), PlushFrame()]
  public var leg = [PlushFrame(), PlushFrame()]
  public var shin = [PlushFrame(), PlushFrame()]
  public var shoe = [PlushFrame(), PlushFrame()]
  public var tail: [SIMD4<Float>] = []
  public var armRoot: [SIMD3<Float>] = []
  public var paw: [SIMD3<Float>] = []
  public var elbow: [SIMD3<Float>] { fore.map(\.origin) }
  public var marks: [String: [SIMD3<Float>]] = [:]
  internal var boundOrder: [String] = []

  /// The named mark's points (a sided bone gives every left point, then every right one).
  public func mark(_ name: String) -> [SIMD3<Float>] {
    switch name {
    case "paw": return paw
    case "elbow": return elbow
    case "arm_root": return armRoot
    case "tail": return tail.map { SIMD3($0.x, $0.y, $0.z) }
    default: return marks[name] ?? []
    }
  }

  /// Points that bound the figure, in the rig's `bound` order.
  public var points: [SIMD3<Float>] { boundOrder.flatMap { mark($0) } }

  internal func frames(_ bone: String) -> [PlushFrame] {
    switch bone {
    case "hips": return [hips]
    case "head": return [head]
    case "leg": return leg
    case "shin": return shin
    case "shoe": return shoe
    default: return [PlushFrame()]
    }
  }
}

extension PlushRigSpec {
  /// Poses the skeleton; `yaw` and `pitch` turn the head on top of the pose.
  public func skeleton(_ p: PlushRigPose, yaw: Float = 0, pitch: Float = 0) -> PlushRigSkeleton {
    var sk = PlushRigSkeleton()
    var fig = PlushFrame.t(0, p.y, 0) * .r(ry(p.view * degrees))
    if p.lie { fig = PlushFrame.t(v(lie.offset)) * .r(rz(lie.roll * degrees)) * fig }
    sk.hips = fig * .t(v(hips)) * .r(euler(p.lean, 0, p.roll))
    sk.head =
      sk.hips * .t(v(head)) * .r(euler(p.head[0], p.head[1], p.head[2])) * .r(ry(yaw))
      * .r(rx(pitch))
    for (i, s) in [Float(-1), 1].enumerated() {
      limbs(&sk, i, s, p, fig)
    }
    let tf = sk.hips * .t(v(tailRoot)) * .r(rx(p.tail * degrees))
    sk.tail = tail.map { SIMD4(tf.apply(SIMD3($0[0], $0[1], $0[2])), $0[3]) }
    sk.armRoot = sk.arm.map { $0.apply(v(armRoot)) }
    sk.paw = sk.fore.map { $0.apply(SIMD3(0, -forearm, 0)) }
    sk.marks = marks.mapValues { placed($0, sk) }
    sk.boundOrder = bound
    return sk
  }

  private func limbs(
    _ sk: inout PlushRigSkeleton, _ i: Int, _ s: Float, _ p: PlushRigPose, _ fig: PlushFrame
  ) {
    let a = i == 0 ? p.armL : p.armR
    sk.arm[i] = sk.hips * .t(s * shoulder[0], shoulder[1], shoulder[2]) * .r(euler(a[0], 0, a[1]))
    sk.fore[i] = sk.arm[i] * .t(0, -upperArm, 0) * .r(rx(-(i == 0 ? p.elbowL : p.elbowR) * degrees))
    let l = i == 0 ? p.legL : p.legR
    let ank = i == 0 ? p.ankleL : p.ankleR
    let kneeAngle = i == 0 ? p.kneeL : p.kneeR
    sk.leg[i] = fig * .t(s * hipJoint[0], hipJoint[1], hipJoint[2]) * .r(euler(l[0], 0, l[1]))
    sk.shin[i] = sk.leg[i] * .t(v(knee)) * .r(rx(kneeAngle * degrees))
    sk.shoe[i] = sk.shin[i] * .t(v(ankle)) * .r(euler(ank - l[0] - kneeAngle, s * p.splay, 0))
  }

  private func placed(_ mark: PlushRigMark, _ sk: PlushRigSkeleton) -> [SIMD3<Float>] {
    let frames = sk.frames(mark.bone)
    if let dirs = mark.directions, let r = mark.radii {
      return [Float(-1), 1].flatMap { s in
        dirs.map { frames[0].apply(simd_normalize(SIMD3($0[0] * s, $0[1], $0[2])) * v(r)) }
      }
    }
    let k = mark.scale ?? 1
    return frames.flatMap { f in mark.points.map { f.apply(k * v($0)) } }
  }

  private func v(_ a: [Float]) -> SIMD3<Float> { SIMD3(a[0], a[1], a[2]) }
}

extension PlushRigPose {
  /// Decodes a pose library: JSON `{ "name": pose }` (BODY.md §2).
  public static func library(from data: Data) throws -> [String: PlushRigPose] {
    try JSONDecoder().decode([String: PlushRigPose].self, from: data)
  }

  /// Blends toward `b` by `t` (BODY.md §2).
  public func blended(_ b: PlushRigPose, _ t: Float) -> PlushRigPose {
    let f = { (x: Float, y: Float) in x + (y - x) * t }
    let vf = { (x: [Float], y: [Float]) in zip(x, y).map { f($0.0, $0.1) } }
    var p = t < 0.5 ? self : b
    p.view = f(view, b.view)
    p.y = f(y, b.y)
    p.lean = f(lean, b.lean)
    p.roll = f(roll, b.roll)
    p.splay = f(splay, b.splay)
    p.head = vf(head, b.head)
    p.armL = vf(armL, b.armL)
    p.armR = vf(armR, b.armR)
    p.legL = vf(legL, b.legL)
    p.legR = vf(legR, b.legR)
    p.ankleL = f(ankleL, b.ankleL)
    p.ankleR = f(ankleR, b.ankleR)
    p.tail = f(tail, b.tail)
    p.elbowL = f(elbowL, b.elbowL)
    p.elbowR = f(elbowR, b.elbowR)
    p.kneeL = f(kneeL, b.kneeL)
    p.kneeR = f(kneeR, b.kneeR)
    p.squash = f(squash, b.squash)
    return p
  }
}
