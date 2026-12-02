import Foundation

internal struct BodyParser {
  private let tokens: [BodyToken]
  private let source: String
  private var at = 0

  internal init(tokens: [BodyToken], source: String) {
    self.tokens = tokens
    self.source = source
  }

  internal mutating func expectEnd() throws {
    guard at == tokens.count else { throw fail("unexpected text after the expression") }
  }

  internal mutating func ternary() throws -> BodyExpr {
    let cond = try binary(level: 0)
    guard take("?") else { return cond }
    let a = try ternary()
    guard take(":") else { throw fail("expected `:`") }
    return .ternary(cond, a, try ternary())
  }

  private static let levels: [[String]] = [
    ["||"], ["&&"], ["==", "!="], ["<", "<=", ">", ">="], ["+", "-"], ["*", "/"],
  ]

  private mutating func binary(level: Int) throws -> BodyExpr {
    guard level < Self.levels.count else { return try unary() }
    var lhs = try binary(level: level + 1)
    while let op = Self.levels[level].first(where: { peek($0) }) {
      at += 1
      lhs = .binary(op, lhs, try binary(level: level + 1))
    }
    return lhs
  }

  private mutating func unary() throws -> BodyExpr {
    if take("-") { return .unary("-", try unary()) }
    if take("!") { return .unary("!", try unary()) }
    return try postfix()
  }

  private mutating func postfix() throws -> BodyExpr {
    var expr = try primary()
    while take(".") {
      guard case .ident(let field)? = next() else { throw fail("expected a swizzle after `.`") }
      guard field.allSatisfy({ "xyz".contains($0) }), (1...3).contains(field.count) else {
        throw fail("`.\(field)` is not a swizzle")
      }
      expr = .swizzle(expr, field)
    }
    return expr
  }

  private mutating func primary() throws -> BodyExpr {
    switch next() {
    case .number(let n)?:
      return .number(n)
    case .ident(let name)?:
      if name == "palette", take(".") {
        guard case .ident(let key)? = next() else { throw fail("expected a palette key") }
        return .name("palette.\(key)")
      }
      guard take("(") else { return .name(name) }
      return .call(name, try arguments())
    case .symbol("(")?:
      let inner = try ternary()
      guard take(")") else { throw fail("expected `)`") }
      return inner
    default:
      throw fail("expected a number, a name or `(`")
    }
  }

  private mutating func arguments() throws -> [BodyExpr] {
    var args: [BodyExpr] = []
    if take(")") { return args }
    repeat {
      args.append(try ternary())
    } while take(",")
    guard take(")") else { throw fail("expected `)` after the arguments") }
    return args
  }

  private func peek(_ symbol: String) -> Bool {
    at < tokens.count && tokens[at] == .symbol(symbol)
  }

  private mutating func take(_ symbol: String) -> Bool {
    guard peek(symbol) else { return false }
    at += 1
    return true
  }

  private mutating func next() -> BodyToken? {
    guard at < tokens.count else { return nil }
    at += 1
    return tokens[at - 1]
  }

  private func fail(_ why: String) -> BodyError {
    .syntax("\(why) in `\(source)`")
  }
}
