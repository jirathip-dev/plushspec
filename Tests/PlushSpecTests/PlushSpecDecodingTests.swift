import Foundation
import PlushSpec
import XCTest

internal final class PlushSpecDecodingTests: XCTestCase {
  internal func testNeutralFixturesDecode() throws {
    let root = try PlushCatalog.bundledSpecRoot()
    let plush = try loadNeutralPlush()
    let scene = try PlushCatalog.loadScene(
      at: root.appendingPathComponent("fixtures/neutral-scene.scene.json"))

    XCTAssertEqual(plush.id, "neutral-plush")
    XCTAssertEqual(plush.schemaVersion, PlushSpec.supportedSchemaVersion)
    XCTAssertFalse(plush.primitives.isEmpty)

    XCTAssertEqual(scene.id, "neutral-studio")
    XCTAssertEqual(scene.backdrop, .studio)
    XCTAssertEqual(scene.schemaVersion, SceneSpec.supportedSchemaVersion)
  }

  internal func testUnsupportedSchemaVersionRejectedEvenWithRenamedFields() throws {
    let url = try PlushCatalog.bundledSpecRoot().appendingPathComponent(
      "fixtures/neutral-plush.plush.json")
    let raw = try String(contentsOf: url, encoding: .utf8)
    let bumped =
      raw
      .replacingOccurrences(of: "\"schema_version\": 1", with: "\"schema_version\": 2")
      .replacingOccurrences(of: "\"tagline\":", with: "\"summary\":")
    let data = Data(bumped.utf8)

    XCTAssertThrowsError(try PlushSpec.decode(from: data)) { error in
      XCTAssertEqual(error as? PlushSpecError, .unsupportedSchemaVersion(2))
    }
  }

  internal func testNegativeSchemaVersionIsMalformedNotUnsupported() throws {
    let url = try PlushCatalog.bundledSpecRoot().appendingPathComponent(
      "fixtures/neutral-plush.plush.json")
    let raw = try String(contentsOf: url, encoding: .utf8)
    let negative = raw.replacingOccurrences(
      of: "\"schema_version\": 1", with: "\"schema_version\": -1")
    XCTAssertNotEqual(negative, raw)
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(negative.utf8))) { error in
      XCTAssertTrue(error is DecodingError, "got \(error)")
    }
  }

  internal func testWrongLengthVectorAndMissingPrimitiveFieldRejected() throws {
    let url = try PlushCatalog.bundledSpecRoot().appendingPathComponent(
      "fixtures/neutral-plush.plush.json")
    let raw = try String(contentsOf: url, encoding: .utf8)

    let badVec = raw.replacingOccurrences(
      of: "\"center\": [\n        0.0,\n        0.15,\n        0.0\n      ]",
      with: "\"center\": [0.0, 0.15]")
    XCTAssertNotEqual(badVec, raw)
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(badVec.utf8)))

    let missingRadii = raw.replacingOccurrences(
      of: "\"radii\": [\n        0.4,\n        0.38,\n        0.38\n      ],\n      ",
      with: "")
    XCTAssertNotEqual(missingRadii, raw)
    XCTAssertThrowsError(try PlushSpec.decode(from: Data(missingRadii.utf8))) { error in
      XCTAssertEqual(
        error as? PlushSpecError,
        .missingPrimitiveField(id: "head_ellipsoid", field: "radii"))
    }
  }

  internal func testOutfitSetsOnlyWearablesAndKeepsTheBody() throws {
    let base = try loadNeutralPlush()
    XCTAssertEqual(base.accessories.chalkDust, 0, "chalk_dust defaults to 0")
    XCTAssertFalse(base.accessories.chalkBucket, "chalk_bucket defaults to false")

    let outfit = try PlushOutfit.decode(from: Data(try loadNeutralOutfitRaw().utf8))
    let dressed = base.wearing(outfit)

    XCTAssertEqual(dressed.accessories.footwear, .climbingShoes)
    XCTAssertEqual(dressed.accessories.chalkDust, 0.4)
    XCTAssertTrue(dressed.accessories.chalkBucket)
    XCTAssertEqual(dressed.palette.shoeAccent, [0.85, 0.7, 0.5])
    XCTAssertNil(base.palette.shoeAccent)
    XCTAssertEqual(dressed.palette.shoeUpper, [0.62, 0.34, 0.22])
    XCTAssertEqual(dressed.palette.shoeSole, [0.12, 0.12, 0.13])

    XCTAssertEqual(dressed.id, base.id)
    XCTAssertEqual(dressed.palette.fur, base.palette.fur)
    XCTAssertEqual(dressed.proportions, base.proportions)
    XCTAssertEqual(dressed.ears, base.ears)
    XCTAssertEqual(dressed.tail, base.tail)
    XCTAssertEqual(dressed.voice, base.voice)
    XCTAssertEqual(dressed.skeleton, base.skeleton)
    XCTAssertEqual(dressed.gait, base.gait)
    XCTAssertEqual(dressed.primitives, base.primitives)
    XCTAssertEqual(dressed.accessories.crownTuft, base.accessories.crownTuft)
    XCTAssertEqual(dressed.accessories.heartMuzzle, base.accessories.heartMuzzle)
    XCTAssertEqual(try loadNeutralPlush(), base, "wearing leaves the base plush unchanged")
  }

  internal func testOutfitRefusesBodyKeysAndUnknownVersions() throws {
    let raw = try loadNeutralOutfitRaw()
    let withGait = raw.replacingOccurrences(
      of: "\"display_name\": \"Trail\",", with: "\"display_name\": \"Trail\", \"gait\": {},")
    XCTAssertNotEqual(withGait, raw)
    XCTAssertThrowsError(try PlushOutfit.decode(from: Data(withGait.utf8)))

    let withFur = raw.replacingOccurrences(
      of: "\"palette\": {", with: "\"palette\": { \"fur\": [1, 0, 0],")
    XCTAssertNotEqual(withFur, raw)
    XCTAssertThrowsError(try PlushOutfit.decode(from: Data(withFur.utf8)))

    let bumped = raw.replacingOccurrences(
      of: "\"schema_version\": 1", with: "\"schema_version\": 2")
    XCTAssertThrowsError(try PlushOutfit.decode(from: Data(bumped.utf8))) { error in
      XCTAssertEqual(error as? PlushSpecError, .unsupportedSchemaVersion(2))
    }
  }
}
