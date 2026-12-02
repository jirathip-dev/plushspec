import Foundation
import simd

internal let degrees = Float.pi / 180

internal func rx(_ a: Float) -> simd_float3x3 {
  simd_float3x3(rows: [SIMD3(1, 0, 0), SIMD3(0, cos(a), -sin(a)), SIMD3(0, sin(a), cos(a))])
}

internal func ry(_ a: Float) -> simd_float3x3 {
  simd_float3x3(rows: [SIMD3(cos(a), 0, sin(a)), SIMD3(0, 1, 0), SIMD3(-sin(a), 0, cos(a))])
}

internal func rz(_ a: Float) -> simd_float3x3 {
  simd_float3x3(rows: [SIMD3(cos(a), -sin(a), 0), SIMD3(sin(a), cos(a), 0), SIMD3(0, 0, 1)])
}

internal func euler(_ x: Float, _ y: Float, _ z: Float) -> simd_float3x3 {
  rx(x * degrees) * ry(y * degrees) * rz(z * degrees)
}

/// A rigid frame with uniform scale: `apply(p) = s * (rotation * p) + origin`.
public struct PlushFrame: Sendable {
  public var rotation: simd_float3x3
  public var origin: SIMD3<Float>
  public var s: Float

  public init(
    rotation: simd_float3x3 = simd_float3x3(1), origin: SIMD3<Float> = .zero, s: Float = 1
  ) {
    self.rotation = rotation
    self.origin = origin
    self.s = s
  }

  public static func t(_ x: Float, _ y: Float, _ z: Float) -> PlushFrame {
    PlushFrame(origin: SIMD3(x, y, z))
  }

  public static func t(_ v: SIMD3<Float>) -> PlushFrame { PlushFrame(origin: v) }

  public static func r(_ m: simd_float3x3) -> PlushFrame { PlushFrame(rotation: m) }

  public static func * (a: PlushFrame, b: PlushFrame) -> PlushFrame {
    PlushFrame(
      rotation: a.rotation * b.rotation, origin: a.s * (a.rotation * b.origin) + a.origin,
      s: a.s * b.s)
  }

  public func apply(_ p: SIMD3<Float>) -> SIMD3<Float> { s * (rotation * p) + origin }

  public var inverse: simd_float4x4 {
    let ri = (1 / s) * rotation.transpose
    let t = -(ri * origin)
    return simd_float4x4(
      columns: (SIMD4(ri.columns.0, 0), SIMD4(ri.columns.1, 0), SIMD4(ri.columns.2, 0), SIMD4(t, 1))
    )
  }
}
