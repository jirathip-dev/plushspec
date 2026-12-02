// swift-tools-version: 6.0
import Foundation
import PackageDescription

let packageDir = URL(fileURLWithPath: #filePath)
  .deletingLastPathComponent()
  .standardizedFileURL.path
let isRootPackage =
  URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
  .standardizedFileURL.path == packageDir

let strict: [SwiftSetting] =
  (ProcessInfo.processInfo.environment["GATEKEEPER_STRICT"] == "1" && isRootPackage)
  ? [.unsafeFlags(["-warnings-as-errors"])]
  : []

let package = Package(
  name: "plushspec",
  platforms: [
    .macOS(.v15),
    .iOS(.v18)
  ],
  products: [
    .library(name: "PlushSpec", targets: ["PlushSpec"])
  ],
  targets: [
    .target(
      name: "PlushSpec",
      resources: [.copy("Resources/spec")],
      swiftSettings: strict
    ),
    .testTarget(
      name: "PlushSpecTests",
      dependencies: ["PlushSpec"],
      swiftSettings: strict
    )
  ]
)
