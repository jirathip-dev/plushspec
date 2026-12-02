import Foundation

public struct Vec3: Equatable, Sendable {
  public var x: Float
  public var y: Float
  public var z: Float

  public init(_ x: Float, _ y: Float, _ z: Float) {
    self.x = x
    self.y = y
    self.z = z
  }
}

/// Pure-Swift reference implementation of `spec/MATH.md` (Schema v1).
public enum SDFMath {
  @inline(__always)
  public static func clamp(_ x: Float, _ lo: Float, _ hi: Float) -> Float {
    min(max(x, lo), hi)
  }

  @inline(__always)
  public static func mix(_ a: Float, _ b: Float, _ t: Float) -> Float {
    a * (1.0 - t) + b * t
  }

  @inline(__always)
  public static func sign(_ x: Float) -> Float {
    x > 0 ? 1 : (x < 0 ? -1 : 0)
  }

  @inline(__always)
  public static func dot(_ a: Vec3, _ b: Vec3) -> Float {
    a.x * b.x + a.y * b.y + a.z * b.z
  }

  @inline(__always)
  public static func length(_ v: Vec3) -> Float {
    sqrt(dot(v, v))
  }

  @inline(__always)
  public static func normalize(_ v: Vec3) -> Vec3 {
    let l = max(length(v), 1e-6)
    return Vec3(v.x / l, v.y / l, v.z / l)
  }

  @inline(__always)
  public static func sub(_ a: Vec3, _ b: Vec3) -> Vec3 {
    Vec3(a.x - b.x, a.y - b.y, a.z - b.z)
  }

  @inline(__always)
  public static func smin(_ a: Float, _ b: Float, _ k: Float) -> Float {
    guard k > 0 else { return min(a, b) }
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return mix(b, a, h) - k * h * (1.0 - h)
  }

  public static func sdSphere(_ p: Vec3, radius r: Float) -> Float {
    length(p) - r
  }

  public static func sdEllipsoid(_ p: Vec3, radii r: Vec3) -> Float {
    let k0 = length(Vec3(p.x / r.x, p.y / r.y, p.z / r.z))
    let k1 = length(Vec3(p.x / (r.x * r.x), p.y / (r.y * r.y), p.z / (r.z * r.z)))
    return k0 * (k0 - 1.0) / max(k1, 1e-5)
  }

  public static func sdRoundBox(_ p: Vec3, halfExtents b: Vec3, radius r: Float) -> Float {
    let q = Vec3(abs(p.x) - b.x + r, abs(p.y) - b.y + r, abs(p.z) - b.z + r)
    let out = length(Vec3(max(q.x, 0), max(q.y, 0), max(q.z, 0)))
    let inside = min(max(q.x, max(q.y, q.z)), 0)
    return out + inside - r
  }

  public static func sdCapsule(_ p: Vec3, a: Vec3, b: Vec3, radius r: Float) -> Float {
    let pa = sub(p, a)
    let ba = sub(b, a)
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0)
    let proj = Vec3(pa.x - ba.x * h, pa.y - ba.y * h, pa.z - ba.z * h)
    return length(proj) - r
  }

  public static func sdRoundCone(_ p: Vec3, a: Vec3, b: Vec3, r1: Float, r2: Float) -> Float {
    let ba = sub(b, a)
    let l2 = dot(ba, ba)
    let rr = r1 - r2
    let a2 = l2 - rr * rr
    let il2 = 1.0 / max(l2, 1e-5)
    let pa = sub(p, a)
    let y = dot(pa, ba)
    let z = y - l2
    let d = Vec3(pa.x * l2 - ba.x * y, pa.y * l2 - ba.y * y, pa.z * l2 - ba.z * y)
    let x2 = dot(d, d)
    let y2 = y * y * l2
    let z2 = z * z * l2
    let k = sign(rr) * rr * rr * x2
    if sign(z) * a2 * z2 > k { return sqrt(x2 + z2) * il2 - r2 }
    if sign(y) * a2 * y2 < k { return sqrt(x2 + y2) * il2 - r1 }
    return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1
  }

  public static func sdCylinder(_ p: Vec3, radius r: Float, halfHeight h: Float) -> Float {
    let dx = abs(hypot(p.x, p.z)) - r
    let dy = abs(p.y) - h
    return min(max(dx, dy), 0.0) + hypot(max(dx, 0.0), max(dy, 0.0))
  }

  public static func evaluatePrimitive(_ primitive: PlushPrimitive, at p: Vec3) -> Float {
    func v(_ arr: [Float]?) -> Vec3 {
      guard let arr, arr.count == 3 else { return Vec3(0, 0, 0) }
      return Vec3(arr[0], arr[1], arr[2])
    }
    switch primitive.kind {
    case .sphere:
      return sdSphere(sub(p, v(primitive.center)), radius: primitive.r ?? 0.5)
    case .ellipsoid:
      return sdEllipsoid(sub(p, v(primitive.center)), radii: v(primitive.radii))
    case .roundBox:
      return sdRoundBox(
        sub(p, v(primitive.center)), halfExtents: v(primitive.halfExtents),
        radius: primitive.r ?? 0)
    case .capsule:
      return sdCapsule(p, a: v(primitive.a), b: v(primitive.b), radius: primitive.r ?? 0.1)
    case .roundCone:
      return sdRoundCone(
        p, a: v(primitive.a), b: v(primitive.b), r1: primitive.r1 ?? 0.1, r2: primitive.r2 ?? 0.1)
    case .cylinder:
      return sdCylinder(
        sub(p, v(primitive.center)), radius: primitive.r ?? 0.5, halfHeight: primitive.h ?? 0.5)
    }
  }

  public static func evaluatePlush(_ spec: PlushSpec, at p: Vec3) -> Float {
    var d: Float = 1e9
    for (idx, primitive) in spec.primitives.enumerated() {
      let ds = evaluatePrimitive(primitive, at: p)
      d = (idx == 0) ? ds : smin(d, ds, primitive.sminK)
    }
    return d
  }

  public static func acesFilm(_ x: Float) -> Float {
    clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0)
  }

  public static func evaluatePlushLighting(
    normal: Vec3,
    lightDir: Vec3,
    viewDir: Vec3,
    albedoLinear: Vec3,
    keyColor: Vec3,
    ambientColor: Vec3,
    rimColor: Vec3,
    wrap: Float,
    rimStrength: Float,
    fuzz: Float,
    ao: Float
  ) -> (linear: Vec3, srgb: Vec3) {
    let n = normalize(normal)
    let l = normalize(lightDir)
    let v = normalize(viewDir)
    let wool: Float = 0.93 + 0.12 * fuzz
    let af = Vec3(albedoLinear.x * wool, albedoLinear.y * wool, albedoLinear.z * wool)
    let diffKey = clamp((dot(n, l) + wrap) / (1.0 + wrap), 0.0, 1.0)
    let hemi = 0.68 + 0.32 * n.y
    let fresnel = pow(1.0 - max(dot(n, v), 0.0), 2.5)

    let lx =
      af.x * (keyColor.x * diffKey + ambientColor.x * hemi) * ao
      + mix(af.x, rimColor.x, 0.50) * fresnel * rimStrength * ao
    let ly =
      af.y * (keyColor.y * diffKey + ambientColor.y * hemi) * ao
      + mix(af.y, rimColor.y, 0.50) * fresnel * rimStrength * ao
    let lz =
      af.z * (keyColor.z * diffKey + ambientColor.z * hemi) * ao
      + mix(af.z, rimColor.z, 0.50) * fresnel * rimStrength * ao

    let linear = Vec3(lx, ly, lz)
    let srgb = Vec3(
      pow(acesFilm(lx), 1.0 / 2.2),
      pow(acesFilm(ly), 1.0 / 2.2),
      pow(acesFilm(lz), 1.0 / 2.2)
    )
    return (linear, srgb)
  }
}
