import Foundation
import simd

internal enum BodyEval {
  internal static func eval(_ expr: BodyExpr, _ env: [String: BodyValue]) throws -> BodyValue {
    switch expr {
    case .number(let n):
      guard let x = Float(n) else { throw BodyError.syntax("bad number `\(n)`") }
      return .float(x)
    case .name(let n):
      guard let v = env[n] else { throw BodyError.unknownName(n) }
      return v
    case .swizzle(let base, let field):
      let c = try eval(base, env).components
      let picked = try field.map { ch -> Float in
        guard let i = "xyz".firstIndex(of: ch)?.utf16Offset(in: "xyz"), i < c.count else {
          throw BodyError.type("`.\(field)`")
        }
        return c[i]
      }
      return try BodyValue.from(picked)
    case .unary(let op, let a):
      let v = try eval(a, env)
      return op == "!" ? .bool(!(try v.boolean())) : try v.map { -$0 }
    case .ternary(let c, let a, let b):
      return try eval(c, env).boolean() ? try eval(a, env) : try eval(b, env)
    case .binary(let op, let a, let b):
      return try binary(op, a, b, env)
    case .call(let f, let args):
      return try BodyCalls.call(f, try args.map { try eval($0, env) }, env)
    }
  }

  private static func binary(
    _ op: String, _ a: BodyExpr, _ b: BodyExpr, _ env: [String: BodyValue]
  ) throws -> BodyValue {
    if op == "&&" { return .bool(try eval(a, env).boolean() && eval(b, env).boolean()) }
    if op == "||" { return .bool(try eval(a, env).boolean() || eval(b, env).boolean()) }
    let x = try eval(a, env)
    let y = try eval(b, env)
    let compare: [String: (Float, Float) -> Bool] = [
      "<": { $0 < $1 }, "<=": { $0 <= $1 }, ">": { $0 > $1 }, ">=": { $0 >= $1 },
      "==": { $0 == $1 }, "!=": { $0 != $1 },
    ]
    if let f = compare[op] { return .bool(f(try x.float(), try y.float())) }
    let arithmetic: [String: (Float, Float) -> Float] = [
      "+": { $0 + $1 }, "-": { $0 - $1 }, "*": { $0 * $1 }, "/": { $0 / $1 },
    ]
    guard let f = arithmetic[op] else { throw BodyError.syntax("unknown operator `\(op)`") }
    return try BodyValue.zip([x, y]) { f($0[0], $0[1]) }
  }
}

internal enum BodyCalls {
  internal static func call(
    _ name: String, _ v: [BodyValue], _ env: [String: BodyValue]
  ) throws -> BodyValue {
    func a(_ i: Int) throws -> BodyValue {
      guard i < v.count else { throw BodyError.type("missing argument \(i)") }
      return v[i]
    }
    let unary: [String: (Float) -> Float] = [
      "abs": { abs($0) }, "fract": BodyMath.fract, "floor": { $0.rounded(.down) },
      "sqrt": { $0.squareRoot() }, "sin": { sin($0) }, "cos": { cos($0) }, "exp": { exp($0) },
      "lin": { pow($0, 2.2) },
    ]
    if let f = unary[name] { return try a(0).map(f) }
    switch name {
    case "normalize":
      let len = try a(0).components.reduce(0) { $0 + $1 * $1 }.squareRoot()
      return try a(0).map { $0 / len }
    case "min": return try BodyValue.zip([a(0), a(1)]) { min($0[0], $0[1]) }
    case "max": return try BodyValue.zip([a(0), a(1)]) { max($0[0], $0[1]) }
    case "pow": return try BodyValue.zip([a(0), a(1)]) { pow($0[0], $0[1]) }
    case "step": return try BodyValue.zip([a(0), a(1)]) { BodyMath.step($0[0], $0[1]) }
    case "clamp":
      return try BodyValue.zip([a(0), a(1), a(2)]) { BodyMath.clamp($0[0], $0[1], $0[2]) }
    case "mix": return try BodyValue.zip([a(0), a(1), a(2)]) { BodyMath.mix($0[0], $0[1], $0[2]) }
    case "smoothstep":
      return try BodyValue.zip([a(0), a(1), a(2)]) { BodyMath.smoothstep($0[0], $0[1], $0[2]) }
    case "atan2": return .float(atan2(try a(0).float(), try a(1).float()))
    case "length": return .float(try a(0).components.reduce(0) { $0 + $1 * $1 }.squareRoot())
    case "dot":
      return .float(zip(try a(0).components, try a(1).components).reduce(0) { $0 + $1.0 * $1.1 })
    case "cross": return .vec3(simd_cross(try a(0).vec3(), try a(1).vec3()))
    case "vec2", "vec3": return try BodyValue.from(v.flatMap(\.components))
    default: return try distanceCall(name, v, env)
    }
  }

  private static func distanceCall(
    _ name: String, _ v: [BodyValue], _ env: [String: BodyValue]
  ) throws -> BodyValue {
    func f(_ i: Int) throws -> Float { try v[i].float() }
    func v3(_ i: Int) throws -> SIMD3<Float> { try v[i].vec3() }
    func v2(_ i: Int) throws -> SIMD2<Float> { try v[i].vec2() }
    switch name {
    case "smin": return .float(BodyMath.smin(try f(0), try f(1), try f(2)))
    case "ellipsoid": return .float(BodyMath.ellipsoid(try v3(0), try v3(1)))
    case "round_cone":
      return .float(BodyMath.roundCone(try v3(0), try v3(1), try v3(2), try f(3), try f(4)))
    case "torus": return .float(BodyMath.torus(try v3(0), try f(1), try f(2)))
    case "heart": return .float(BodyMath.heart(try v2(0)))
    case "segment": return .float(BodyMath.segment(try v2(0), try v2(1), try v2(2)))
    case "vnoise": return .float(BodyNoise.vnoise(try v3(0)))
    case "worley": return .float(BodyNoise.worley(try v3(0)))
    case "sherpa": return .float(BodyNoise.sherpa(try v3(0), clump: try v[1].boolean()))
    case "bead_eye":
      let kind = try (env["eye_kind"] ?? .float(0)).float()
      let blink = try (env["blink"] ?? .float(0)).float()
      return .float(
        BodyNoise.beadEye(
          try v3(0), try v3(1), side: try f(2), radius: try f(3), kind: kind, blink: blink))
    case "eye_dir":
      let look = try (env["look"] ?? .vec2(.zero)).vec2()
      return .vec3(BodyNoise.eyeDir(side: try f(0), base: try v3(1), gain: try v2(2), look: look))
    default:
      throw BodyError.unknownFunction(name)
    }
  }
}
