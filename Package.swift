// swift-tools-version: 6.2

import PackageDescription

let package = Package(
	name: "KrakenImage",
	defaultLocalization: "en",
	platforms: [
		.iOS(.v17),
		.macOS(.v14),
		.tvOS(.v17),
		.watchOS(.v10),
		.visionOS(.v1),
	],
	products: [
		.library(name: "KrakenImage", targets: ["KrakenImage"]),
	],
	targets: [
		.target(name: "KrakenImage", resources: [.process("Resources")]),
		.testTarget(name: "KrakenImageTests", dependencies: ["KrakenImage"], exclude: ["Fixtures"]),
	],
	swiftLanguageModes: [.v6],
)
