// swift-tools-version: 6.2

import PackageDescription

let package = Package(
	name: "KrakenImage",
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
		.target(name: "KrakenImage"),
		.testTarget(name: "KrakenImageTests", dependencies: ["KrakenImage"]),
	],
	swiftLanguageModes: [.v6],
)
