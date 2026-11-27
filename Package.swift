// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "OCQuota",
  platforms: [.macOS(.v14)],
  products: [
    .executable(name: "OCQuota", targets: ["OCQuota"]),
    .executable(name: "OCQuotaTests", targets: ["OCQuotaTests"]),
    .library(name: "OCQuotaCore", targets: ["OCQuotaCore"]),
  ],
  targets: [
    .executableTarget(name: "OCQuota", dependencies: ["OCQuotaCore"]),
    .executableTarget(name: "OCQuotaTests", dependencies: ["OCQuotaCore"]),
    .target(name: "OCQuotaCore"),
  ]
)
