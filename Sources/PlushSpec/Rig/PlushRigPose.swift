import Foundation

/// One pose of the rig in degrees (BODY.md §2); a missing field keeps the stand's value.
public struct PlushRigPose: Codable, Equatable, Sendable {
  public var label = ""
  public var view: Float = 30
  public var y: Float = 0
  public var lean: Float = 0
  public var roll: Float = 0
  public var splay: Float = 22
  public var head: [Float] = [0, 0, 0]
  public var armL: [Float] = [-52, -14]
  public var armR: [Float] = [-52, 14]
  public var legL: [Float] = [0, 0]
  public var legR: [Float] = [0, 0]
  public var ankleL: Float = 0
  public var ankleR: Float = 0
  public var tail: Float = 0
  public var elbowL: Float = 0
  public var elbowR: Float = 0
  public var kneeL: Float = 0
  public var kneeR: Float = 0
  public var squash: Float = 0
  public var eyes = "open"
  public var tongue = false
  public var mouth = false
  public var chalky = false
  public var lie = false

  public init() {}

  private enum CodingKeys: String, CodingKey {
    case label, view, y, lean, roll, splay, head, armL, armR, legL, legR, ankleL, ankleR, tail,
      elbowL, elbowR, kneeL, kneeR, squash, eyes, tongue, mouth, chalky, lie
  }

  /// Missing fields keep the stand's defaults, so a library lists only what a pose changes.
  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    label = try c.decodeIfPresent(String.self, forKey: .label) ?? label
    view = try c.decodeIfPresent(Float.self, forKey: .view) ?? view
    y = try c.decodeIfPresent(Float.self, forKey: .y) ?? y
    lean = try c.decodeIfPresent(Float.self, forKey: .lean) ?? lean
    roll = try c.decodeIfPresent(Float.self, forKey: .roll) ?? roll
    splay = try c.decodeIfPresent(Float.self, forKey: .splay) ?? splay
    head = try c.decodeIfPresent([Float].self, forKey: .head) ?? head
    armL = try c.decodeIfPresent([Float].self, forKey: .armL) ?? armL
    armR = try c.decodeIfPresent([Float].self, forKey: .armR) ?? armR
    legL = try c.decodeIfPresent([Float].self, forKey: .legL) ?? legL
    legR = try c.decodeIfPresent([Float].self, forKey: .legR) ?? legR
    ankleL = try c.decodeIfPresent(Float.self, forKey: .ankleL) ?? ankleL
    ankleR = try c.decodeIfPresent(Float.self, forKey: .ankleR) ?? ankleR
    tail = try c.decodeIfPresent(Float.self, forKey: .tail) ?? tail
    elbowL = try c.decodeIfPresent(Float.self, forKey: .elbowL) ?? elbowL
    elbowR = try c.decodeIfPresent(Float.self, forKey: .elbowR) ?? elbowR
    kneeL = try c.decodeIfPresent(Float.self, forKey: .kneeL) ?? kneeL
    kneeR = try c.decodeIfPresent(Float.self, forKey: .kneeR) ?? kneeR
    squash = try c.decodeIfPresent(Float.self, forKey: .squash) ?? squash
    eyes = try c.decodeIfPresent(String.self, forKey: .eyes) ?? eyes
    tongue = try c.decodeIfPresent(Bool.self, forKey: .tongue) ?? tongue
    mouth = try c.decodeIfPresent(Bool.self, forKey: .mouth) ?? mouth
    chalky = try c.decodeIfPresent(Bool.self, forKey: .chalky) ?? chalky
    lie = try c.decodeIfPresent(Bool.self, forKey: .lie) ?? lie
  }
}
