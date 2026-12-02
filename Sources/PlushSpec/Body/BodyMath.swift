import Foundation
import simd

internal enum BodyMath {
  internal static func mix(_ x: Float, _ y: Float, _ t: Float) -> Float { x + (y - x) * t }

  internal static func clamp(_ x: Float, _ lo: Float, _ hi: Float) -> Float { min(max(x, lo), hi) }

  internal static func smoothstep(_ e0: Float, _ e1: Float, _ x: Float) -> Float {
    let t = clamp((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)
  }

  internal static func step(_ edge: Float, _ x: Float) -> Float { x < edge ? 0 : 1 }

  internal static func fract(_ x: Float) -> Float { min(x - x.rounded(.down), 0.99999994) }

  internal static func sign(_ x: Float) -> Float { x > 0 ? 1 : (x < 0 ? -1 : 0) }

  internal static func normalize(_ v: SIMD3<Float>) -> SIMD3<Float> { v / simd_length(v) }

  internal static func smin(_ a: Float, _ b: Float, _ k: Float) -> Float {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0, 1)
    return mix(b, a, h) - k * h * (1 - h)
  }

  internal static func ellipsoid(_ p: SIMD3<Float>, _ r: SIMD3<Float>) -> Float {
    let k0 = simd_length(p / r)
    let k1 = simd_length(p / (r * r))
    return k0 * (k0 - 1) / max(k1, 1e-5)
  }

  internal static func roundCone(
    _ p: SIMD3<Float>, _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ r1: Float, _ r2: Float
  ) -> Float {
    let ba = b - a
    let l2 = simd_dot(ba, ba)
    let rr = r1 - r2
    let a2 = l2 - rr * rr
    let il2 = 1 / max(l2, 1e-5)
    let pa = p - a
    let along = simd_dot(pa, ba)
    let past = along - l2
    let perp = pa * l2 - ba * along
    let x2 = simd_dot(perp, perp)
    let y2 = along * along * l2
    let z2 = past * past * l2
    let bound = sign(rr) * rr * rr * x2
    if sign(past) * a2 * z2 > bound { return (x2 + z2).squareRoot() * il2 - r2 }
    if sign(along) * a2 * y2 < bound { return (x2 + y2).squareRoot() * il2 - r1 }
    return ((x2 * a2 * il2).squareRoot() + along * rr) * il2 - r1
  }

  internal static func torus(_ p: SIMD3<Float>, _ big: Float, _ r: Float) -> Float {
    simd_length(SIMD2(simd_length(SIMD2(p.x, p.z)) - big, p.y)) - r
  }

  internal static func heart(_ v: SIMD2<Float>) -> Float {
    let p = SIMD2(abs(v.x), v.y)
    if p.y + p.x > 1 {
      let q = p - SIMD2(0.25, 0.75)
      return simd_dot(q, q).squareRoot() - Float(2).squareRoot() / 4
    }
    let q1 = p - SIMD2(0, 1)
    let q2 = p - 0.5 * max(p.x + p.y, 0)
    return min(simd_dot(q1, q1), simd_dot(q2, q2)).squareRoot() * sign(p.x - p.y)
  }

  internal static func segment(_ p: SIMD2<Float>, _ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float {
    let pa = p - a
    let ba = b - a
    let h = clamp(simd_dot(pa, ba) / max(simd_dot(ba, ba), 1e-5), 0, 1)
    return simd_length(pa - ba * h)
  }
}
