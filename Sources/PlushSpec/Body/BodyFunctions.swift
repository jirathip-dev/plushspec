import Foundation

/// The body language's functions and their result types (BODY.md §3).
public enum BodyFunctions {
  private static let sameAsFirst: Set<String> = [
    "abs", "fract", "floor", "sqrt", "sin", "cos", "exp", "normalize", "lin",
  ]

  private static let fixed: [String: ([BodyType], BodyType)] = [
    "atan2": ([.float, .float], .float),
    "cross": ([.vec3, .vec3], .vec3),
    "smin": ([.float, .float, .float], .float),
    "ellipsoid": ([.vec3, .vec3], .float),
    "round_cone": ([.vec3, .vec3, .vec3, .float, .float], .float),
    "torus": ([.vec3, .float, .float], .float),
    "heart": ([.vec2], .float),
    "segment": ([.vec2, .vec2, .vec2], .float),
    "vnoise": ([.vec3], .float),
    "worley": ([.vec3], .float),
    "sherpa": ([.vec3, .bool], .float),
    "bead_eye": ([.vec3, .vec3, .float, .float], .float),
    "eye_dir": ([.float, .vec3, .vec2], .vec3),
  ]

  public static var names: Set<String> {
    sameAsFirst.union(fixed.keys).union([
      "min", "max", "clamp", "mix", "step", "smoothstep", "pow", "length", "dot", "vec2", "vec3",
    ])
  }

  public static func result(_ f: String, _ args: [BodyType]) throws -> BodyType {
    if let (want, out) = fixed[f] {
      guard args == want else { throw BodyError.type("`\(f)` wants \(want), got \(args)") }
      return out
    }
    if sameAsFirst.contains(f) {
      guard args.count == 1, args[0] != .bool else {
        throw BodyError.type("`\(f)` wants one number")
      }
      return args[0]
    }
    return try numericResult(f, args)
  }

  private static func numericResult(_ f: String, _ args: [BodyType]) throws -> BodyType {
    guard !args.contains(.bool) else { throw BodyError.type("`\(f)` on a bool") }
    switch (f, args.count) {
    case ("vec2", _), ("vec3", _):
      let width = f == "vec2" ? 2 : 3
      guard args.reduce(0, { $0 + $1.width }) == width else {
        throw BodyError.type("`\(f)` wants \(width) components")
      }
      return .vector(width)
    case ("length", 1):
      return .float
    case ("dot", 2):
      guard args[0] == args[1], args[0] != .float else {
        throw BodyError.type("`dot` wants two vectors")
      }
      return .float
    case ("min", 2), ("max", 2), ("pow", 2), ("step", 2):
      return try broadcast(f, args)
    case ("clamp", 3), ("mix", 3), ("smoothstep", 3):
      return try broadcast(f, args)
    default:
      throw BodyError.unknownFunction(f)
    }
  }

  private static func broadcast(_ f: String, _ args: [BodyType]) throws -> BodyType {
    let vectors = Set(args.filter { $0 != .float })
    guard vectors.count <= 1 else { throw BodyError.type("`\(f)` mixes \(vectors)") }
    return vectors.first ?? .float
  }
}
