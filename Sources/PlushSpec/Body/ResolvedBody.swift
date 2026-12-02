import Foundation

/// A typed `let`: name, parsed expression and type.
public struct ResolvedLet: Equatable, Sendable {
  public let name: String
  public let expr: BodyExpr
  public let type: BodyType
}

/// A resolved space: its name, bone (`root`, `hips`, `head`, `leg.L` …) and divisor.
public struct ResolvedSpace: Equatable, Sendable {
  public let name: String
  public let bone: String
  public let scale: Float?
}

/// A resolved part: material index, distance and condition.
public struct ResolvedPart: Equatable, Sendable {
  public let material: Int
  public let d: BodyExpr
  public let when: BodyExpr?
}

/// A resolved paint rule: condition and the fields it sets, in surface order.
public struct ResolvedRule: Equatable, Sendable {
  public let when: BodyExpr?
  public let sets: [(String, BodyExpr)]

  public static func == (a: ResolvedRule, b: ResolvedRule) -> Bool {
    a.when == b.when && a.sets.map(\.0) == b.sets.map(\.0) && a.sets.map(\.1) == b.sets.map(\.1)
  }
}

/// A material's resolved paint.
public struct ResolvedPaint: Equatable, Sendable {
  public let base: ResolvedRule
  public let lets: [ResolvedLet]
  public let rules: [ResolvedRule]
}

/// A body ready to evaluate or compile: every name expanded, parsed and typed (BODY.md §3–4).
public struct ResolvedBody: Equatable, Sendable {
  public static let surfaceFields: [(String, BodyType)] = [
    ("alb", .vec3), ("spec", .float), ("gloss", .float), ("wrap", .float), ("sheen", .float),
    ("emit", .vec3),
  ]

  public let spaces: [ResolvedSpace]
  public let lets: [ResolvedLet]
  public let parts: [ResolvedPart]
  public let materials: [String]
  public let paints: [ResolvedPaint]
  public let bound: [[Float]]

  public init(_ body: PlushBody) throws {
    spaces = try Self.expandSpaces(body.spaces)
    var env = BodyNames.base
    for space in spaces { env[space.name] = .vec3 }
    lets = try Self.typed(body.lets, &env)
    materials = body.materials
    parts = try body.parts.map { part in
      guard let index = body.materials.firstIndex(of: part.material) else {
        throw BodyError.unknownName("material \(part.material)")
      }
      let d = try BodyExpr.parse(part.d)
      _ = try BodyTyper.require(try BodyTyper.infer(d, env), .float, "a part's `d`")
      let when = try part.when.map { try BodyExpr.parse($0) }
      if let when {
        _ = try BodyTyper.require(try BodyTyper.infer(when, env), .bool, "a part's `when`")
      }
      return ResolvedPart(material: index, d: d, when: when)
    }
    paints = try body.materials.map { try Self.paint(body.paint[$0], env) }
    bound = body.bound
  }

  internal static func expandSpaces(_ spaces: [String: PlushSpace]) throws -> [ResolvedSpace] {
    try spaces.keys.sorted().flatMap { name -> [ResolvedSpace] in
      let space = spaces[name] ?? PlushSpace(bone: "root", scale: nil)
      let sides = name.contains("{side}") ? ["L", "R"] : [""]
      return try sides.map { side in
        let bone =
          side.isEmpty ? space.bone : space.bone.replacingOccurrences(of: "{side}", with: side)
        guard BodyNames.bones.contains(bone) else { throw BodyError.unknownName("bone \(bone)") }
        return ResolvedSpace(
          name: name.replacingOccurrences(of: "{side}", with: side), bone: bone, scale: space.scale)
      }
    }
  }

  internal static func typed(_ lets: [PlushLet], _ env: inout [String: BodyType]) throws
    -> [ResolvedLet]
  {
    try expandSides(lets).map { entry in
      let expr = try BodyExpr.parse(entry.expr)
      let type = try BodyTyper.infer(expr, env)
      env[entry.name] = type
      return ResolvedLet(name: entry.name, expr: expr, type: type)
    }
  }

  internal static func expandSides(_ lets: [PlushLet]) -> [PlushLet] {
    lets.flatMap { entry -> [PlushLet] in
      guard entry.name.contains("{side}") else { return [entry] }
      return ["L", "R"].map {
        PlushLet(
          name: entry.name.replacingOccurrences(of: "{side}", with: $0),
          expr: entry.expr.replacingOccurrences(of: "{side}", with: $0))
      }
    }
  }

  private static func paint(_ paint: PlushPaint?, _ bodyEnv: [String: BodyType]) throws
    -> ResolvedPaint
  {
    let paint = paint ?? PlushPaint(base: [:], lets: [], rules: [])
    var env = bodyEnv
    for (field, type) in surfaceFields { env[field] = type }
    let lets = try typed(paint.lets, &env)
    let base = try rule(PlushPaintRule(name: nil, when: nil, sides: nil, set: paint.base), env)
    let rules = try paint.rules.flatMap { r -> [PlushPaintRule] in
      guard r.sides == true else { return [r] }
      return ["L", "R"].map { side in
        PlushPaintRule(
          name: r.name, when: r.when?.replacingOccurrences(of: "{side}", with: side), sides: nil,
          set: r.set.mapValues { $0.replacingOccurrences(of: "{side}", with: side) })
      }
    }.map { try rule($0, env) }
    return ResolvedPaint(base: base, lets: lets, rules: rules)
  }

  private static func rule(_ r: PlushPaintRule, _ env: [String: BodyType]) throws -> ResolvedRule {
    let when = try r.when.map { try BodyExpr.parse($0) }
    if let when {
      _ = try BodyTyper.require(try BodyTyper.infer(when, env), .bool, "a rule's `when`")
    }
    let sets = try surfaceFields.compactMap { field, type -> (String, BodyExpr)? in
      guard let source = r.set[field] else { return nil }
      let expr = try BodyExpr.parse(source)
      _ = try BodyTyper.require(try BodyTyper.infer(expr, env), type, "the `\(field)` field")
      return (field, expr)
    }
    guard sets.count == r.set.count else {
      throw BodyError.unknownName("a surface field in \(r.set.keys)")
    }
    return ResolvedRule(when: when, sets: sets)
  }
}
