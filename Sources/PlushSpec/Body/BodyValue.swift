import Foundation

/// A value of the body language: a float, a `vec2`, a `vec3` or a bool.
public enum BodyValue: Equatable, Sendable {
  case float(Float)
  case vec2(SIMD2<Float>)
  case vec3(SIMD3<Float>)
  case bool(Bool)

  internal var components: [Float] {
    switch self {
    case .float(let x): return [x]
    case .vec2(let v): return [v.x, v.y]
    case .vec3(let v): return [v.x, v.y, v.z]
    case .bool(let b): return [b ? 1 : 0]
    }
  }

  internal static func from(_ c: [Float]) throws -> BodyValue {
    switch c.count {
    case 1: return .float(c[0])
    case 2: return .vec2(SIMD2(c[0], c[1]))
    case 3: return .vec3(SIMD3(c[0], c[1], c[2]))
    default: throw BodyError.type("\(c.count) components")
    }
  }

  internal func float() throws -> Float {
    guard case .float(let x) = self else { throw BodyError.type("wanted a float, got \(self)") }
    return x
  }

  internal func boolean() throws -> Bool {
    guard case .bool(let b) = self else { throw BodyError.type("wanted a bool, got \(self)") }
    return b
  }

  internal func vec3() throws -> SIMD3<Float> {
    guard case .vec3(let v) = self else { throw BodyError.type("wanted a vec3, got \(self)") }
    return v
  }

  internal func vec2() throws -> SIMD2<Float> {
    guard case .vec2(let v) = self else { throw BodyError.type("wanted a vec2, got \(self)") }
    return v
  }

  internal func map(_ f: (Float) -> Float) throws -> BodyValue {
    try Self.from(components.map(f))
  }

  internal static func zip(_ values: [BodyValue], _ f: ([Float]) -> Float) throws -> BodyValue {
    let parts = values.map(\.components)
    let width = parts.map(\.count).max() ?? 1
    let out = (0..<width).map { i in f(parts.map { $0.count == 1 ? $0[0] : $0[i] }) }
    return try from(out)
  }
}
