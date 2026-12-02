import Foundation
import PlushSpec
import XCTest

internal final class BodyConformanceTests: XCTestCase {
  internal func testSkeletonMatchesFixture() throws {
    let fixture = try loadBodyFixture()
    let plush = try loadNeutralPlush()
    let poses = try loadNeutralPoses()
    for c in fixture.skeleton {
      let pose = try XCTUnwrap(poses[c.pose])
      let sk = plush.rig.skeleton(pose, yaw: c.yaw, pitch: c.pitch)
      let joints: [String: SIMD3<Float>] = [
        "hips": sk.hips.origin, "head": sk.head.origin, "shin_L": sk.shin[0].origin,
        "shoe_R": sk.shoe[1].origin, "paw_L": sk.paw[0], "paw_R": sk.paw[1], "elbow_R": sk.elbow[1],
        "arm_root_L": sk.armRoot[0], "tail3": SIMD3(sk.tail[3].x, sk.tail[3].y, sk.tail[3].z),
      ]
      for (name, value) in joints {
        guard case .point(let want) = c.expected[name] else { return XCTFail("\(name) missing") }
        assertClose(value, want, fixture.tolerance, "\(c.pose) \(name)")
      }
      for mark in ["eye", "boot_tip"] {
        guard case .points(let want) = c.expected["\(mark)_mark"] else { return XCTFail(mark) }
        let got = sk.mark(mark)
        XCTAssertEqual(got.count, want.count)
        for (g, w) in zip(got, want) { assertClose(g, w, fixture.tolerance, "\(c.pose) \(mark)") }
      }
      guard case .count(let n) = c.expected["point_count"] else { return XCTFail("point_count") }
      XCTAssertEqual(sk.points.count, n)
    }
  }

  internal func testBodySamplesMatchFixture() throws {
    let fixture = try loadBodyFixture()
    XCTAssertEqual(fixture.schemaVersion, PlushSpec.supportedSchemaVersion)
    let plush = try loadNeutralPlush()
    let dressed = plush.wearing(try loadNeutralOutfit())
    let poses = try loadNeutralPoses()
    let tol = fixture.tolerance
    for c in fixture.cases {
      let spec = c.outfit ? dressed : plush
      let body = try spec.resolvedBody()
      let sk = spec.rig.skeleton(try XCTUnwrap(poses[c.pose]), yaw: c.yaw, pitch: c.pitch)
      var channels = BodyChannels()
      channels.floats = c.channels
      channels.pokeAt = simd3(c.pokeAt)
      channels.look = SIMD2(c.look[0], c.look[1])
      let s = try body.sample(
        at: simd3(c.point), skeleton: sk, palette: spec.palette, channels: channels)
      assertClose(s.distance, c.expected.distance, tol, "\(c.name) distance")
      XCTAssertEqual(s.part.map { body.materials[$0] }, c.expected.part, c.name)
      let e = c.expected.surface
      assertClose(s.surface.alb, e.alb, tol, "\(c.name) alb")
      assertClose(s.surface.emit, e.emit, tol, "\(c.name) emit")
      assertClose(s.surface.spec, e.spec, tol, "\(c.name) spec")
      assertClose(s.surface.gloss, e.gloss, tol, "\(c.name) gloss")
      assertClose(s.surface.wrap, e.wrap, tol, "\(c.name) wrap")
      assertClose(s.surface.sheen, e.sheen, tol, "\(c.name) sheen")
    }
  }

  internal func testNoiseMatchesFixture() throws {
    let fixture = try loadBodyFixture()
    let tol = fixture.noiseTolerance
    for c in fixture.noise {
      let p = simd3(c.point)
      assertClose(BodyNoise.vnoise(p), c.vnoise, tol, "vnoise \(c.point)")
      assertClose(BodyNoise.worley(p), c.worley, tol, "worley \(c.point)")
      assertClose(BodyNoise.sherpa(p, clump: false), c.sherpa, tol, "sherpa \(c.point)")
      assertClose(BodyNoise.sherpa(p, clump: true), c.sherpaClump, tol, "sherpa clump \(c.point)")
    }
  }
}
