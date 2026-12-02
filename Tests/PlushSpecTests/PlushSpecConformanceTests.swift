import Foundation
import PlushSpec
import XCTest

internal final class PlushSpecConformanceTests: XCTestCase {
  internal func testPrimitiveAndSminConformance() throws {
    let fixture = try loadFixture()
    XCTAssertEqual(fixture.schemaVersion, PlushSpec.supportedSchemaVersion)
    let tol = fixture.tolerance

    for tc in fixture.primitives {
      let actual = SDFMath.evaluatePrimitive(tc.primitive, at: vec(tc.point))
      XCTAssertEqual(
        actual, tc.expectedDistance, accuracy: tol, "Primitive mismatch for \(tc.name)")
    }

    for tc in fixture.smin {
      let actual = SDFMath.smin(tc.a, tc.b, tc.k)
      XCTAssertEqual(
        actual, tc.expected, accuracy: tol, "smin mismatch for (\(tc.a), \(tc.b), k=\(tc.k))")
    }
  }

  internal func testPlushPrimitiveTreeConformance() throws {
    let fixture = try loadFixture()
    let plush = try loadNeutralPlush()
    XCTAssertEqual(plush.id, fixture.plushEval.plushID)
    let tol = fixture.tolerance

    for (i, tc) in fixture.plushEval.cases.enumerated() {
      let actual = SDFMath.evaluatePlush(plush, at: vec(tc.point))
      XCTAssertEqual(actual, tc.expectedDistance, accuracy: tol, "Plush eval mismatch at case \(i)")
    }
  }

  internal func testLightingConformance() throws {
    let fixture = try loadFixture()
    let tol = fixture.tolerance

    for tc in fixture.lighting {
      let result = SDFMath.evaluatePlushLighting(
        normal: vec(tc.normal),
        lightDir: vec(tc.lightDir),
        viewDir: vec(tc.viewDir),
        albedoLinear: vec(tc.albedoLinear),
        keyColor: vec(tc.keyColor),
        ambientColor: vec(tc.ambientColor),
        rimColor: vec(tc.rimColor),
        wrap: tc.wrap,
        rimStrength: tc.rimStrength,
        fuzz: tc.fuzz,
        ao: tc.ao
      )
      XCTAssertEqual(result.linear.x, tc.expectedLinear[0], accuracy: tol, "\(tc.name) linear.x")
      XCTAssertEqual(result.linear.y, tc.expectedLinear[1], accuracy: tol, "\(tc.name) linear.y")
      XCTAssertEqual(result.linear.z, tc.expectedLinear[2], accuracy: tol, "\(tc.name) linear.z")

      XCTAssertEqual(result.srgb.x, tc.expectedSRGB[0], accuracy: tol, "\(tc.name) srgb.x")
      XCTAssertEqual(result.srgb.y, tc.expectedSRGB[1], accuracy: tol, "\(tc.name) srgb.y")
      XCTAssertEqual(result.srgb.z, tc.expectedSRGB[2], accuracy: tol, "\(tc.name) srgb.z")
    }
  }

  internal func testGaitConformance() throws {
    let fixture = try loadFixture()
    let plush = try loadNeutralPlush()
    let tol = fixture.tolerance

    for tc in fixture.gait {
      XCTAssertEqual(plush.id, tc.plushID)
      let pose = PlushGaitSolver.sample(gait: plush.gait, phase: tc.phase, speed: tc.speed)
      XCTAssertEqual(pose.footLZ, tc.expected.footLZ, accuracy: tol, "\(tc.name) footLZ")
      XCTAssertEqual(pose.footRZ, tc.expected.footRZ, accuracy: tol, "\(tc.name) footRZ")
      XCTAssertEqual(pose.footLY, tc.expected.footLY, accuracy: tol, "\(tc.name) footLY")
      XCTAssertEqual(pose.footRY, tc.expected.footRY, accuracy: tol, "\(tc.name) footRY")
      XCTAssertEqual(
        pose.pelvisYOffset, tc.expected.pelvisYOffset, accuracy: tol, "\(tc.name) pelvisYOffset")
      XCTAssertEqual(pose.torsoRoll, tc.expected.torsoRoll, accuracy: tol, "\(tc.name) torsoRoll")
      XCTAssertEqual(pose.armLSwing, tc.expected.armLSwing, accuracy: tol, "\(tc.name) armLSwing")
      XCTAssertEqual(pose.armRSwing, tc.expected.armRSwing, accuracy: tol, "\(tc.name) armRSwing")
      XCTAssertEqual(pose.earBounce, tc.expected.earBounce, accuracy: tol, "\(tc.name) earBounce")
      XCTAssertEqual(pose.tailYaw, tc.expected.tailYaw, accuracy: tol, "\(tc.name) tailYaw")
    }
  }

  internal func testRootSpecMatchesBundledResourcesByteForByte() throws {
    let packageRoot = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let canonicalSpec = packageRoot.appendingPathComponent("spec", isDirectory: true)
    let bundledSpec = try PlushCatalog.bundledSpecRoot()

    let fm = FileManager.default
    let enumerator = fm.enumerator(
      at: canonicalSpec, includingPropertiesForKeys: [.isRegularFileKey])
    var checked = 0
    while let fileURL = enumerator?.nextObject() as? URL {
      let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey])
      guard values.isRegularFile == true else { continue }
      let relPath = fileURL.path.replacingOccurrences(of: canonicalSpec.path + "/", with: "")
      let bundledURL = bundledSpec.appendingPathComponent(relPath)
      XCTAssertTrue(fm.fileExists(atPath: bundledURL.path), "Missing bundled spec file: \(relPath)")
      let a = try Data(contentsOf: fileURL)
      let b = try Data(contentsOf: bundledURL)
      XCTAssertEqual(a, b, "Bundled spec drifted from canonical spec/\(relPath)")
      checked += 1
    }
    XCTAssertGreaterThanOrEqual(checked, 6)
    let bundledRoot = bundledSpec.resolvingSymlinksInPath().pathComponents.count
    let bundled = fm.enumerator(at: bundledSpec, includingPropertiesForKeys: [.isRegularFileKey])
    while let fileURL = bundled?.nextObject() as? URL {
      let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey])
      guard values.isRegularFile == true else { continue }
      let relPath = fileURL.resolvingSymlinksInPath().pathComponents.dropFirst(bundledRoot)
        .joined(separator: "/")
      XCTAssertTrue(
        fm.fileExists(atPath: canonicalSpec.appendingPathComponent(relPath).path),
        "Bundled spec has a file canonical spec/ lacks: \(relPath)")
    }
  }
}
