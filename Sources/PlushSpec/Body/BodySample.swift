import Foundation
import simd

/// The host's channel values (BODY.md §3); unset floats are 0 except the scales and blush size.
public struct BodyChannels: Equatable, Sendable {
  public var floats: [String: Float] = [
    "head_scale": 1, "fur_scale": 1, "eye_scale": 1, "blush_size": 1,
  ]
  public var pokeAt = SIMD3<Float>.zero
  public var look = SIMD2<Float>.zero

  public init() {}
}

/// A painted surface (BODY.md §4).
public struct BodySurface: Equatable, Sendable {
  public var alb = SIMD3<Float>(repeating: 0.5)
  public var spec: Float = 0
  public var gloss: Float = 8
  public var wrap: Float = 0
  public var sheen: Float = 0
  public var emit = SIMD3<Float>.zero

  public init() {}
}

/// The figure at one point: distance, winning part (a material index) and its surface.
public struct BodySample: Equatable, Sendable {
  public let distance: Float
  public let part: Int?
  public let surface: BodySurface
}

extension ResolvedBody {
  /// Evaluates the body at `p` (figure space) for a posed skeleton, palette and channels.
  public func sample(
    at p: SIMD3<Float>, skeleton sk: PlushRigSkeleton, palette: PlushPalette,
    channels: BodyChannels
  ) throws -> BodySample {
    var env = BodyEnvironment.base(p, sk, palette, channels)
    for space in spaces {
      var local = p
      if space.bone != "root", let frame = BodyEnvironment.frame(space.bone, sk) {
        let q = frame.inverse * SIMD4(p, 1)
        local = SIMD3(q.x, q.y, q.z)
      }
      if let k = space.scale { local /= k }
      env[space.name] = .vec3(local)
    }
    for entry in lets { env[entry.name] = try BodyEval.eval(entry.expr, env) }
    var distance: Float = 1e9
    var part: Int?
    for candidate in parts {
      if let when = candidate.when, !(try BodyEval.eval(when, env).boolean()) { continue }
      let d = try BodyEval.eval(candidate.d, env).float()
      if d < distance {
        distance = d
        part = candidate.material
      }
    }
    guard let index = part, index < paints.count else {
      return BodySample(distance: distance, part: part, surface: BodySurface())
    }
    return BodySample(distance: distance, part: part, surface: try paint(paints[index], &env))
  }

  private func paint(_ paint: ResolvedPaint, _ env: inout [String: BodyValue]) throws -> BodySurface
  {
    let start = BodySurface()
    env["alb"] = .vec3(start.alb)
    env["spec"] = .float(start.spec)
    env["gloss"] = .float(start.gloss)
    env["wrap"] = .float(start.wrap)
    env["sheen"] = .float(start.sheen)
    env["emit"] = .vec3(start.emit)
    for entry in paint.lets { env[entry.name] = try BodyEval.eval(entry.expr, env) }
    for rule in [paint.base] + paint.rules {
      if let when = rule.when, !(try BodyEval.eval(when, env).boolean()) { continue }
      for (field, expr) in rule.sets { env[field] = try BodyEval.eval(expr, env) }
    }
    var s = BodySurface()
    s.alb = try (env["alb"] ?? .vec3(start.alb)).vec3()
    s.spec = try (env["spec"] ?? .float(0)).float()
    s.gloss = try (env["gloss"] ?? .float(8)).float()
    s.wrap = try (env["wrap"] ?? .float(0)).float()
    s.sheen = try (env["sheen"] ?? .float(0)).float()
    s.emit = try (env["emit"] ?? .vec3(.zero)).vec3()
    return s
  }
}

internal enum BodyEnvironment {
  internal static func frame(_ bone: String, _ sk: PlushRigSkeleton) -> PlushFrame? {
    switch bone {
    case "hips": return sk.hips
    case "head": return sk.head
    case "leg.L": return sk.leg[0]
    case "leg.R": return sk.leg[1]
    case "shin.L": return sk.shin[0]
    case "shin.R": return sk.shin[1]
    case "shoe.L": return sk.shoe[0]
    case "shoe.R": return sk.shoe[1]
    default: return nil
    }
  }

  internal static func base(
    _ p: SIMD3<Float>, _ sk: PlushRigSkeleton, _ palette: PlushPalette, _ channels: BodyChannels
  ) -> [String: BodyValue] {
    var env: [String: BodyValue] = ["p": .vec3(p)]
    for name in BodyNames.channels.keys { env[name] = .float(channels.floats[name] ?? 0) }
    env["poke_at"] = .vec3(channels.pokeAt)
    env["look"] = .vec2(channels.look)
    for (i, side) in ["L", "R"].enumerated() {
      env["arm_root_\(side)"] = .vec3(sk.armRoot[i])
      env["elbow_\(side)"] = .vec3(sk.elbow[i])
      env["paw_\(side)"] = .vec3(sk.paw[i])
    }
    for (i, t) in sk.tail.enumerated() {
      env["tail\(i)"] = .vec3(SIMD3(t.x, t.y, t.z))
      env["tail\(i)_r"] = .float(t.w)
    }
    let colours: [String: [Float]] = [
      "fur": palette.fur, "belly": palette.belly, "inner_ear": palette.innerEar,
      "muzzle": palette.muzzle, "paw_pad": palette.pawPad, "blush": palette.blush,
      "stitch": palette.stitch, "shoe_upper": palette.shoeUpper, "shoe_sole": palette.shoeSole,
      "shoe_accent": palette.shoeAccent ?? palette.shoeUpper,
    ]
    for (key, c) in colours where c.count == 3 {
      env["palette.\(key)"] = .vec3(SIMD3(c[0], c[1], c[2]))
    }
    return env
  }
}
