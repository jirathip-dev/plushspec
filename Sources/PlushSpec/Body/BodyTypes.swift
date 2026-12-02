import Foundation

/// The value types of the body language.
public enum BodyType: Equatable, Sendable {
  case float, vec2, vec3, bool

  public var width: Int {
    switch self {
    case .float, .bool: return 1
    case .vec2: return 2
    case .vec3: return 3
    }
  }

  internal static func vector(_ n: Int) -> BodyType {
    n == 1 ? .float : (n == 2 ? .vec2 : .vec3)
  }
}

/// The names every body expression may read before its own lets (BODY.md §3).
public enum BodyNames {
  public static let channels: [String: BodyType] = [
    "ear_L": .float, "ear_R": .float, "crest": .float, "blink": .float, "eye_kind": .float,
    "mouth": .float, "poke_at": .vec3, "poke": .float, "head_scale": .float, "fur_scale": .float,
    "eye_scale": .float, "blush_amount": .float, "blush_size": .float, "chalk_L": .float,
    "chalk_R": .float, "shoe_only": .float, "props": .float, "look": .vec2,
  ]

  public static let joints: [String] = [
    "arm_root_L", "arm_root_R", "elbow_L", "elbow_R", "paw_L", "paw_R", "tail0", "tail1", "tail2",
    "tail3",
  ]

  public static let palette: [String] = [
    "fur", "belly", "inner_ear", "muzzle", "paw_pad", "blush", "stitch", "shoe_upper", "shoe_sole",
    "shoe_accent",
  ]

  public static let bones: [String] = [
    "root", "hips", "head", "leg.L", "leg.R", "shin.L", "shin.R", "shoe.L", "shoe.R",
  ]

  public static var base: [String: BodyType] {
    var env = channels
    env["p"] = .vec3
    for j in joints { env[j] = .vec3 }
    for i in 0..<4 { env["tail\(i)_r"] = .float }
    for key in palette { env["palette.\(key)"] = .vec3 }
    return env
  }
}

/// Infers expression types (BODY.md §3) and refuses ill-typed expressions.
public enum BodyTyper {
  public static func infer(_ expr: BodyExpr, _ env: [String: BodyType]) throws -> BodyType {
    switch expr {
    case .number:
      return .float
    case .name(let n):
      guard let t = env[n] else { throw BodyError.unknownName(n) }
      return t
    case .swizzle(let base, let field):
      let t = try infer(base, env)
      guard t != .bool, t != .float else { throw BodyError.type("swizzle `.\(field)` on a \(t)") }
      let maxIndex = field.map { "xyz".firstIndex(of: $0)?.utf16Offset(in: "xyz") ?? 3 }.max() ?? 0
      guard maxIndex < t.width else { throw BodyError.type("`.\(field)` reads past a \(t)") }
      return .vector(field.count)
    case .unary(let op, let a):
      let t = try infer(a, env)
      if op == "!" { return try require(t, .bool, "`!`") }
      guard t != .bool else { throw BodyError.type("`-` on a bool") }
      return t
    case .binary(let op, let a, let b):
      return try binary(op, try infer(a, env), try infer(b, env))
    case .ternary(let c, let a, let b):
      _ = try require(try infer(c, env), .bool, "a `?` condition")
      let ta = try infer(a, env)
      return try require(try infer(b, env), ta, "the two branches of `?`")
    case .call(let f, let args):
      return try BodyFunctions.result(f, try args.map { try infer($0, env) })
    }
  }

  private static func binary(_ op: String, _ a: BodyType, _ b: BodyType) throws -> BodyType {
    switch op {
    case "&&", "||":
      _ = try require(a, .bool, "`\(op)`")
      return try require(b, .bool, "`\(op)`")
    case "<", "<=", ">", ">=", "==", "!=":
      _ = try require(a, .float, "`\(op)`")
      _ = try require(b, .float, "`\(op)`")
      return .bool
    default:
      guard a != .bool, b != .bool else { throw BodyError.type("`\(op)` on a bool") }
      if a == b || b == .float { return a }
      if a == .float { return b }
      throw BodyError.type("`\(op)` on a \(a) and a \(b)")
    }
  }

  internal static func require(_ t: BodyType, _ want: BodyType, _ what: String) throws -> BodyType {
    guard t == want else { throw BodyError.type("\(what) wants a \(want), got a \(t)") }
    return t
  }
}
