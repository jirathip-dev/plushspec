import Foundation
import PlushSpec
import XCTest

internal final class BodyLanguageTests: XCTestCase {
  internal func testParserFollowsCPrecedenceAndKeepsLexemes() throws {
    XCTAssertEqual(
      try BodyExpr.parse("a + b * 2"),
      .binary("+", .name("a"), .binary("*", .name("b"), .number("2"))))
    XCTAssertEqual(
      try BodyExpr.parse("-x.y * 0.50"),
      .binary("*", .unary("-", .swizzle(.name("x"), "y")), .number("0.50")))
    XCTAssertEqual(
      try BodyExpr.parse("a < 1e3 && !b || c ? d : e ? f : g"),
      .ternary(
        .binary(
          "||", .binary("&&", .binary("<", .name("a"), .number("1e3")), .unary("!", .name("b"))),
          .name("c")),
        .name("d"), .ternary(.name("e"), .name("f"), .name("g"))))
    XCTAssertEqual(try BodyExpr.parse("palette.fur.xy"), .swizzle(.name("palette.fur"), "xy"))
    XCTAssertEqual(try BodyExpr.parse("f(1, (2))"), .call("f", [.number("1"), .number("2")]))
  }

  internal func testParserRefusesBadText() {
    for bad in ["a +", "f(1,", "a.w", "1 @ 2", "(a", "a ? b", "a b"] {
      XCTAssertThrowsError(try BodyExpr.parse(bad), bad) { error in
        guard case .syntax = error as? BodyError else { return XCTFail("\(bad): \(error)") }
      }
    }
  }

  internal func testTyperInfersAndRefuses() throws {
    let env: [String: BodyType] = ["v": .vec3, "u": .vec2, "f": .float, "b": .bool]
    func type(_ s: String) throws -> BodyType { try BodyTyper.infer(try BodyExpr.parse(s), env) }
    XCTAssertEqual(try type("v * 2.0 + v"), .vec3)
    XCTAssertEqual(try type("v.xy"), .vec2)
    XCTAssertEqual(try type("mix(v, v, f)"), .vec3)
    XCTAssertEqual(try type("vec3(u, f)"), .vec3)
    XCTAssertEqual(try type("f < 1.0 && b"), .bool)
    for bad in ["v + u", "u.z", "f.x", "b + 1.0", "v < 1.0", "b ? v : f", "length(b)", "vec3(f)"] {
      XCTAssertThrowsError(try type(bad), bad)
    }
    XCTAssertThrowsError(try type("missing")) {
      XCTAssertEqual($0 as? BodyError, .unknownName("missing"))
    }
    XCTAssertThrowsError(try type("nope(f)")) {
      XCTAssertEqual($0 as? BodyError, .unknownFunction("nope"))
    }
  }

  internal func testSidesExpandLeftThenRight() throws {
    let body = try loadNeutralPlush().resolvedBody()
    let names = body.lets.map(\.name)
    let left = try XCTUnwrap(names.firstIndex(of: "leg_L"))
    XCTAssertEqual(names[left + 1], "leg_R")
    XCTAssertTrue(body.spaces.contains { $0.name == "l_R" && $0.bone == "leg.R" })
    let skin = body.paints[0]
    XCTAssertEqual(skin.rules.count, 8, "two sided rules expand to four")
  }
}
