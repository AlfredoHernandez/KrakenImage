//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImageCacheLoadTests {
	private let url = URL(filePath: "/any")

	@Test(arguments: [
		(target: nil, expected: CGSize(width: 800, height: 400)),
		(target: CGSize(width: 100, height: 50), expected: CGSize(width: 100, height: 50)),
		(target: CGSize(width: 99.5, height: 10), expected: CGSize(width: 100, height: 50)),
		(target: CGSize.zero, expected: CGSize(width: 800, height: 400)),
	] as [(target: CGSize?, expected: CGSize)])
	func `Loads an image with the pixels that cover the target`(target: CGSize?, expected: CGSize) async throws {
		let loader = try ImageDataLoaderStub(data: TestImage.data(width: 800, height: 400))

		let image = try await ImageCache().image(from: url, targetPixelSize: target, loader: loader)

		#expect(CGSize(width: image.width, height: image.height) == expected)
	}

	@Test
	func `Shares the image with the views that use the same loader`() async throws {
		let sut = ImageCache()
		let loader = try ImageDataLoaderStub(data: TestImage.data())
		let request = ImageRequest(url: url, targetSize: nil)
		let shownImage = try await ImagePipeline(loader: loader, cache: sut).image(for: request)

		#expect(try await sut.image(from: url, loader: loader) === shownImage.cgImage)
	}

	@Test
	func `Shares the image with the views that have no loader of their own`() async throws {
		let sut = ImageCache()
		let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
		try TestImage.data().write(to: file)
		defer { try? FileManager.default.removeItem(at: file) }

		let image = try await sut.image(from: file)

		let pipeline = ImagePipeline(loader: EnvironmentValues().imageDataLoader, cache: sut)
		#expect(pipeline.cachedImage(for: ImageRequest(url: file, targetSize: nil))?.cgImage === image)
	}

	@Test
	func `Throws when the image does not load`() async {
		let loader = ImageDataLoaderStub(data: Data("not-an-image".utf8))

		await #expect(throws: ImageLoadingError.invalidImageData) {
			try await ImageCache().image(from: url, loader: loader)
		}
	}
}
