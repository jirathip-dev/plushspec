import Foundation

/// A named coordinate space: `inverse(bone) · p / scale` (BODY.md §3).
public struct PlushSpace: Codable, Equatable, Sendable {
  public let bone: String
  public let scale: Float?
}

/// One `[name, expression]` entry of a `let` list.
public struct PlushLet: Codable, Equatable, Sendable {
  public let name: String
  public let expr: String

  public init(name: String, expr: String) {
    self.name = name
    self.expr = expr
  }

  public init(from decoder: Decoder) throws {
    var c = try decoder.unkeyedContainer()
    name = try c.decode(String.self)
    expr = try c.decode(String.self)
  }

  public func encode(to encoder: Encoder) throws {
    var c = encoder.unkeyedContainer()
    try c.encode(name)
    try c.encode(expr)
  }
}

/// A part of the figure: a distance, its material and an optional condition.
public struct PlushPart: Codable, Equatable, Sendable {
  public let material: String
  public let d: String
  public let when: String?
  public let layer: Float?
}

/// One paint rule: when `when` holds, set the named surface fields.
public struct PlushPaintRule: Codable, Equatable, Sendable {
  public let name: String?
  public let when: String?
  public let sides: Bool?
  public let set: [String: String]
}

/// A material's paint: base fields, lets and ordered rules (BODY.md §4).
public struct PlushPaint: Codable, Equatable, Sendable {
  public let base: [String: String]
  public let lets: [PlushLet]
  public let rules: [PlushPaintRule]

  private enum CodingKeys: String, CodingKey {
    case base, rules
    case lets = "let"
  }

  public init(base: [String: String], lets: [PlushLet], rules: [PlushPaintRule]) {
    self.base = base
    self.lets = lets
    self.rules = rules
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    base = try c.decodeIfPresent([String: String].self, forKey: .base) ?? [:]
    lets = try c.decodeIfPresent([PlushLet].self, forKey: .lets) ?? []
    rules = try c.decodeIfPresent([PlushPaintRule].self, forKey: .rules) ?? []
  }
}

/// A recipe's body: spaces, lets, parts, materials and paint (BODY.md §3–4).
public struct PlushBody: Codable, Equatable, Sendable {
  public internal(set) var spaces: [String: PlushSpace]
  public internal(set) var lets: [PlushLet]
  public internal(set) var parts: [PlushPart]
  public internal(set) var materials: [String]
  public internal(set) var paint: [String: PlushPaint]
  public internal(set) var bound: [[Float]]

  private enum CodingKeys: String, CodingKey {
    case spaces, parts, materials, paint, bound
    case lets = "let"
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    spaces = try c.decodeIfPresent([String: PlushSpace].self, forKey: .spaces) ?? [:]
    lets = try c.decodeIfPresent([PlushLet].self, forKey: .lets) ?? []
    parts = try c.decodeIfPresent([PlushPart].self, forKey: .parts) ?? []
    materials = try c.decodeIfPresent([String].self, forKey: .materials) ?? []
    paint = try c.decodeIfPresent([String: PlushPaint].self, forKey: .paint) ?? [:]
    bound = try c.decodeIfPresent([[Float]].self, forKey: .bound) ?? []
  }

  internal init(
    spaces: [String: PlushSpace], lets: [PlushLet], parts: [PlushPart], materials: [String],
    paint: [String: PlushPaint], bound: [[Float]] = []
  ) {
    self.spaces = spaces
    self.lets = lets
    self.parts = parts
    self.materials = materials
    self.paint = paint
    self.bound = bound
  }

  /// This body with `extra` layered on top (BODY.md §5): lets and rules replace by name.
  public func merged(with extra: PlushBody) -> PlushBody {
    var out = self
    out.spaces.merge(extra.spaces) { _, new in new }
    for entry in extra.lets {
      if let i = out.lets.firstIndex(where: { $0.name == entry.name }) {
        out.lets[i] = entry
      } else {
        out.lets.append(entry)
      }
    }
    let layered = out.parts.enumerated().map {
      ($0.element.layer ?? Float($0.offset * 10), $0.element)
    }
    out.parts = (layered + extra.parts.map { ($0.layer ?? 1e9, $0) })
      .enumerated().sorted { ($0.element.0, $0.offset) < ($1.element.0, $1.offset) }.map(
        \.element.1)
    out.materials += extra.materials.filter { !out.materials.contains($0) }
    out.bound += extra.bound
    for (material, paint) in extra.paint {
      out.paint[material] = out.paint[material].map { $0.merged(with: paint) } ?? paint
    }
    return out
  }
}

extension PlushPaint {
  internal func merged(with extra: PlushPaint) -> PlushPaint {
    var rules = self.rules
    for rule in extra.rules {
      if let name = rule.name, let i = rules.firstIndex(where: { $0.name == name }) {
        rules[i] = rule
      } else {
        rules.append(rule)
      }
    }
    return PlushPaint(
      base: base.merging(extra.base) { _, new in new }, lets: lets + extra.lets, rules: rules)
  }
}
