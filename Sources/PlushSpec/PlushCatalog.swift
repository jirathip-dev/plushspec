import Foundation

/// Loads versioned `PlushSpec` and `SceneSpec` files from app-owned directories or bundled neutral fixtures.
public enum PlushCatalog {
  public static func bundledSpecRoot() throws -> URL {
    guard let url = Bundle.module.url(forResource: "spec", withExtension: nil) else {
      throw PlushSpecError.missingResource("Resources/spec")
    }
    return url
  }

  public static func loadPlush(at url: URL) throws -> PlushSpec {
    try PlushSpec.decode(from: Data(contentsOf: url))
  }

  public static func loadScene(at url: URL) throws -> SceneSpec {
    try SceneSpec.decode(from: Data(contentsOf: url))
  }

  public static func loadOutfit(at url: URL) throws -> PlushOutfit {
    try PlushOutfit.decode(from: Data(contentsOf: url))
  }

  public static func loadAllOutfits(in directory: URL) throws -> [PlushOutfit] {
    let urls = try FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "json" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
    return try urls.map { try loadOutfit(at: $0) }
  }

  public static func loadAllPlushes(in directory: URL) throws -> [PlushSpec] {
    let urls = try FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "json" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
    return try urls.map { try loadPlush(at: $0) }
  }

  public static func loadAllScenes(in directory: URL) throws -> [SceneSpec] {
    let urls = try FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "json" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
    return try urls.map { try loadScene(at: $0) }
  }

  public static func loadPlush(id: String, in directory: URL) throws -> PlushSpec {
    let all = try loadAllPlushes(in: directory)
    guard let match = all.first(where: { $0.id == id }) else {
      throw PlushSpecError.missingResource("plush:\(id)")
    }
    return match
  }

  public static func loadScene(id: String, in directory: URL) throws -> SceneSpec {
    let all = try loadAllScenes(in: directory)
    guard let match = all.first(where: { $0.id == id }) else {
      throw PlushSpecError.missingResource("scene:\(id)")
    }
    return match
  }
}
