import Foundation

/// One expression of the body language (BODY.md §3); numbers keep their source text.
public indirect enum BodyExpr: Equatable, Sendable {
  case number(String)
  case name(String)
  case call(String, [BodyExpr])
  case unary(String, BodyExpr)
  case binary(String, BodyExpr, BodyExpr)
  case ternary(BodyExpr, BodyExpr, BodyExpr)
  case swizzle(BodyExpr, String)

  /// Parses `source`, or throws `BodyError.syntax` naming the position.
  public static func parse(_ source: String) throws -> BodyExpr {
    var parser = BodyParser(tokens: try BodyLexer.tokens(of: source), source: source)
    let expr = try parser.ternary()
    try parser.expectEnd()
    return expr
  }

  /// Every name the expression reads.
  public var names: Set<String> {
    switch self {
    case .number:
      return []
    case .name(let n):
      return [n]
    case .call(_, let args):
      return args.reduce(into: Set<String>()) { $0.formUnion($1.names) }
    case .unary(_, let a), .swizzle(let a, _):
      return a.names
    case .binary(_, let a, let b):
      return a.names.union(b.names)
    case .ternary(let c, let a, let b):
      return c.names.union(a.names).union(b.names)
    }
  }
}

/// Why a body could not be read.
public enum BodyError: Error, Equatable, Sendable {
  case syntax(String)
  case unknownName(String)
  case unknownFunction(String)
  case type(String)
}

internal enum BodyToken: Equatable {
  case number(String)
  case ident(String)
  case symbol(String)
}

internal enum BodyLexer {
  private static let symbols = [
    "&&", "||", "<=", ">=", "==", "!=", "+", "-", "*", "/", "<", ">", "!", "?", ":", "(", ")", ",",
    ".",
  ]

  internal static func tokens(of source: String) throws -> [BodyToken] {
    let chars = Array(source)
    var out: [BodyToken] = []
    var i = 0
    while i < chars.count {
      let c = chars[i]
      if c.isWhitespace {
        i += 1
      } else if c.isNumber || (c == "." && i + 1 < chars.count && chars[i + 1].isNumber) {
        let (lexeme, next) = number(chars, from: i)
        out.append(.number(lexeme))
        i = next
      } else if c.isLetter || c == "_" {
        var j = i
        while j < chars.count, chars[j].isLetter || chars[j].isNumber || chars[j] == "_" { j += 1 }
        out.append(.ident(String(chars[i..<j])))
        i = j
      } else if let s = symbols.first(where: { matches($0, chars, at: i) }) {
        out.append(.symbol(s))
        i += s.count
      } else {
        throw BodyError.syntax("unexpected `\(c)` at \(i)")
      }
    }
    return out
  }

  private static func matches(_ s: String, _ chars: [Character], at i: Int) -> Bool {
    let sc = Array(s)
    guard i + sc.count <= chars.count else { return false }
    return Array(chars[i..<(i + sc.count)]) == sc
  }

  private static func number(_ chars: [Character], from start: Int) -> (String, Int) {
    var j = start
    while j < chars.count, chars[j].isNumber || chars[j] == "." { j += 1 }
    if j < chars.count, chars[j] == "e" || chars[j] == "E" {
      var k = j + 1
      if k < chars.count, chars[k] == "-" || chars[k] == "+" { k += 1 }
      if k < chars.count, chars[k].isNumber {
        j = k
        while j < chars.count, chars[j].isNumber { j += 1 }
      }
    }
    return (String(chars[start..<j]), j)
  }
}
