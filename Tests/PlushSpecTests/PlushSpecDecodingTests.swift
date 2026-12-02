import Foundation
import PlushSpec
import XCTest

internal final class PlushSpecDecodingTests: XCTestCase {
  private func neutralRaw() throws -> String {
    try String(contentsOf: try fixtureURL("neutral-plush.plush.json"), encoding: .utf8)
  }

  internal func testNeutralFixturesDecode() throws {
    let plush = try loadNeutralPlush()
    let scene = try PlushCatalog.loadScene(at: try fixtureURL("neutral-scene.scene.json"))
    let outfit = try loadNeutralOutfit()
    let poses = try loadNeutralPoses()
    XCTAssertEqual(plush.id, "neutral-plush")
    XCTAssertEqual(plush.schemaVersion, 2)
    XCTAssertEqual(try plush.resolvedBody().materials, ["skin", "eye"])
    XCTAssertEqual(outfit.id, "neutral-boots")
    XCTAssertEqual(scene.backdrop, .studio)
    XCTAssertEqual(scene.schemaVersion, SceneSpec.supportedSchemaVersion)
    XCTAssertEqual(Set(poses.keys), ["stand", "wave", "sit", "rest"])
    var stand = PlushRigPose()
    stand.label = "Stand"
    XCTAssertEqual(poses["stand"], stand, "a pose names only what it changes")
    XCTAssertEqual(poses["wave"]?.view, 10)
    XCTAssertEqual(poses["wave"]?.splay, 22, "missing fields keep the stand's value")
  }

  internal func testUnknownSchemaVersionsAreRefused() throws {
    let raw = try neutralRaw()
    for version in [1, 3] {
      let bumped =
        raw
        .replacingOccurrences(of: "\"schema_version\": 2", with: "\"schema_version\": \(version)")
        .replacingOccurrences(of: "\"tagline\":", with: "\"summary\":")
      XCTAssertThrowsError(try PlushSpec.decode(from: Data(bumped.utf8))) { error in
        XCTAssertEqual(error as? PlushSpecError, .unsupportedSchemaVersion(version))
      }
    }
    let negative = raw.replacingOccurrences(
      of: "\"schema_version\": 2", with: "\"schema_version\": -1")
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(negative.utf8))) { error in
      XCTAssertTrue(error is DecodingError, "got \(error)")
    }
  }

  internal func testBadRecipesAreRefused() throws {
    let raw = try neutralRaw()
    let shortVector = raw.replacingOccurrences(
      of: "\"hips\": [\n      0,\n      0.5,\n      0\n    ]", with: "\"hips\": [0, 0.5]")
    XCTAssertNotEqual(shortVector, raw)
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(shortVector.utf8)))
    let badName = raw.replacingOccurrences(of: "ellipsoid(b, ", with: "ellipsoid(nowhere, ")
    XCTAssertNotEqual(badName, raw)
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(badName.utf8))) { error in
      XCTAssertEqual(error as? BodyError, .unknownName("nowhere"))
    }
    let badBone = raw.replacingOccurrences(of: "\"bone\": \"hips\"", with: "\"bone\": \"wing\"")
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(badBone.utf8)))
  }

  internal func testOutfitLayersOntoTheBody() throws {
    let plush = try loadNeutralPlush()
    let outfit = try loadNeutralOutfit()
    let dressed = plush.wearing(outfit)
    XCTAssertEqual(dressed.chalk, 0.5)
    XCTAssertEqual(dressed.palette.shoeUpper, [0.6, 0.35, 0.2])
    XCTAssertEqual(dressed.palette.fur, plush.palette.fur)
    let limb = try XCTUnwrap(dressed.body.lets.first { $0.name == "limb_{side}" })
    XCTAssertEqual(
      limb.expr, "leg_{side}", "a let replaces the base entry of the same name in place")
    XCTAssertEqual(
      dressed.body.lets.firstIndex { $0.name == "limb_{side}" },
      plush.body.lets.firstIndex { $0.name == "limb_{side}" })
    XCTAssertEqual(
      dressed.body.parts.map(\.material), ["skin", "boot", "boot", "eye", "eye", "crate"])
    XCTAssertEqual(dressed.body.materials, ["skin", "eye", "boot", "crate"])
    XCTAssertEqual(dressed.body.bound.count, 2)
    let pads = try XCTUnwrap(dressed.body.paint["skin"]?.rules.first { $0.name == "pads" })
    XCTAssertEqual(pads.when, "1.0 < 0.0", "a rule replaces the rule of the same name")
    XCTAssertEqual(dressed.body.paint["skin"]?.rules.count, plush.body.paint["skin"]?.rules.count)
    XCTAssertEqual(plush, try loadNeutralPlush(), "wearing leaves the base plush unchanged")
  }

  internal func testOutfitRefusesUnknownKeysAndVersions() throws {
    let raw = try String(contentsOf: try fixtureURL("neutral-outfit.outfit.json"), encoding: .utf8)
    let withGait = raw.replacingOccurrences(
      of: "\"display_name\": \"Boots\",", with: "\"display_name\": \"Boots\", \"gait\": {},")
    XCTAssertNotEqual(withGait, raw)
    XCTAssertThrowsError(try PlushOutfit.decode(from: Data(withGait.utf8)))
    let withFur = raw.replacingOccurrences(
      of: "\"palette\": {", with: "\"palette\": { \"fur\": [1, 0, 0],")
    XCTAssertThrowsError(try PlushOutfit.decode(from: Data(withFur.utf8)))
    let bumped = raw.replacingOccurrences(
      of: "\"schema_version\": 2", with: "\"schema_version\": 1")
    XCTAssertThrowsError(try PlushOutfit.decode(from: Data(bumped.utf8))) { error in
      XCTAssertEqual(error as? PlushSpecError, .unsupportedSchemaVersion(1))
    }
  }
}
