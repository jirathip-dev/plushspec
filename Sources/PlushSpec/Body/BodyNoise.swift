import Foundation
import simd

/// The body language's noise and eye functions (MATH.md §7).
public enum BodyNoise {
  private static let invPi = Float(bitPattern: 0x3EA2_F984)

  public static func hash1(_ p: SIMD3<Float>) -> Float {
    let q =
      SIMD3(
        BodyMath.fract(p.x * invPi + 0.1), BodyMath.fract(p.y * invPi + 0.1),
        BodyMath.fract(p.z * invPi + 0.1)) * 17
    return BodyMath.fract(q.x * q.y * q.z * (q.x + q.y + q.z))
  }

  public static func hash3(_ p: SIMD3<Float>) -> SIMD3<Float> {
    let q = SIMD3(
      simd_dot(p, SIMD3(127.1, 311.7, 74.7)), simd_dot(p, SIMD3(269.5, 183.3, 246.1)),
      simd_dot(p, SIMD3(113.5, 271.9, 124.6)))
    return SIMD3(
      BodyMath.fract(sin(q.x) * 43_758.547), BodyMath.fract(sin(q.y) * 43_758.547),
      BodyMath.fract(sin(q.z) * 43_758.547))
  }

  public static func vnoise(_ x: SIMD3<Float>) -> Float {
    let i = SIMD3(x.x.rounded(.down), x.y.rounded(.down), x.z.rounded(.down))
    let fr = SIMD3(BodyMath.fract(x.x), BodyMath.fract(x.y), BodyMath.fract(x.z))
    let f = fr * fr * (3 - 2 * fr)
    let h = { (dx: Float, dy: Float, dz: Float) in hash1(i + SIMD3(dx, dy, dz)) }
    let m = BodyMath.mix
    return m(
      m(m(h(0, 0, 0), h(1, 0, 0), f.x), m(h(0, 1, 0), h(1, 1, 0), f.x), f.y),
      m(m(h(0, 0, 1), h(1, 0, 1), f.x), m(h(0, 1, 1), h(1, 1, 1), f.x), f.y), f.z)
  }

  public static func worley(_ point: SIMD3<Float>) -> Float {
    let cell = SIMD3(point.x.rounded(.down), point.y.rounded(.down), point.z.rounded(.down))
    let frac = SIMD3(BodyMath.fract(point.x), BodyMath.fract(point.y), BodyMath.fract(point.z))
    var best: Float = 8
    let offsets: [Float] = [-1, 0, 1]
    for dz in offsets {
      for dy in offsets {
        for dx in offsets {
          let offset = SIMD3(dx, dy, dz)
          let delta = offset + hash3(cell + offset) * 0.8 + SIMD3(repeating: 0.1) - frac
          best = min(best, simd_dot(delta, delta))
        }
      }
    }
    return best.squareRoot()
  }

  public static func sherpa(_ p: SIMD3<Float>, clump: Bool) -> Float {
    let a = worley(p * 27)
    let b = worley(p * 43 + SIMD3(repeating: 7.1))
    let s = BodyMath.smoothstep
    if clump { return 0.8 * s(0.95, 0.05, a) * (0.85 + 0.15 * s(0.9, 0.2, b)) }
    let lp = 1 - s(0, 0.13, abs(a - 0.36))
    return 0.55 * s(0.78, 0.12, a) + 0.25 * lp + 0.3 * s(0.7, 0.1, b)
  }

  public static func beadEye(
    _ q: SIMD3<Float>, _ n: SIMD3<Float>, side s: Float, radius r: Float, kind: Float, blink: Float
  ) -> Float {
    let tx = s * BodyMath.normalize(simd_cross(SIMD3(0, 1, 0), n))
    let ty = simd_cross(n, tx) * s
    let local = SIMD3(simd_dot(q, tx), simd_dot(q, ty), simd_dot(q, n))
    let e = BodyMath.ellipsoid
    if kind == 0 || kind == 3 { return e(local, SIMD3(r, r * BodyMath.mix(1, 0.16, blink), r)) }
    if kind == 1 { return e(local, SIMD3(r, r * 0.16, r)) }
    if kind == 2 { return e(local, SIMD3(r, r * BodyMath.mix(0.45, 0.16, blink), r)) }
    if kind == 6 {
      return max(e(local - SIMD3(0, -0.15 * r, 0), SIMD3(r * 1.12, r * 0.9, r)), local.y + 0.05 * r)
    }
    var arc = SIMD2(local.x / r, local.y / r)
    let d2: Float
    if kind == 4 {
      arc.y += 0.7 * arc.x * arc.x
      d2 = BodyMath.segment(arc, SIMD2(-1.05, -0.25), SIMD2(1.05, -0.25))
    } else {
      arc.y = abs(arc.y)
      d2 = BodyMath.segment(arc, SIMD2(1.0, 0.62), SIMD2(-0.95, 0.0))
    }
    let edge = SIMD2((d2 - 0.2) * r, abs(local.z) - r * 0.55)
    return min(max(edge.x, edge.y), 0) + simd_length(SIMD2(max(edge.x, 0), max(edge.y, 0)))
  }

  public static func eyeDir(
    side s: Float, base: SIMD3<Float>, gain: SIMD2<Float>, look: SIMD2<Float>
  ) -> SIMD3<Float> {
    let d = BodyMath.normalize(SIMD3(base.x * s, base.y, base.z))
    return BodyMath.normalize(d + SIMD3(look.x * gain.x, look.y * gain.y, 0))
  }
}
