//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
struct SystemImageMemoryCacheTests {
	@Test
	func `Keeps an image whose bitmap has exactly the size of the limit`() async throws {
		let image = try await makeImage()
		let sut = SystemImageMemoryCache(limit: image.cgImage.bytesPerRow * image.height)
		let unlimited = SystemImageMemoryCache(limit: .max)

		sut.insert(image, for: key("a"))
		unlimited.insert(image, for: key("a"))

		// The system can empty both at any time.
		#expect(sut.image(for: key("a")) === unlimited.image(for: key("a")))
	}

	@Test
	func `Does not keep an image whose bitmap is larger than the limit`() async throws {
		let image = try await makeImage()
		let sut = SystemImageMemoryCache(limit: image.cgImage.bytesPerRow * image.height - 1)

		sut.insert(image, for: key("a"))

		#expect(sut.image(for: key("a")) == nil)
	}

	@Test
	func `Drops images when all of them are larger than the limit`() async throws {
		let images = try await [makeImage(), makeImage(), makeImage()]
		let sut = SystemImageMemoryCache(limit: images[0].cgImage.bytesPerRow * images[0].height * 2)
		let keys = [key("a"), key("b"), key("c")]

		for (key, image) in zip(keys, images) {
			sut.insert(image, for: key)
		}

		#expect(keys.count { sut.image(for: $0) != nil } <= 2)
	}

	@Test
	func `Removes only the image of its key`() async throws {
		let image = try await makeImage()
		let sut = SystemImageMemoryCache(limit: .max)
		let untouched = SystemImageMemoryCache(limit: .max)
		for name in ["a", "b"] {
			sut.insert(image, for: key(name))
			untouched.insert(image, for: key(name))
		}

		sut.removeImage(for: key("a"))

		#expect(sut.image(for: key("a")) == nil)
		#expect(sut.image(for: key("b")) === untouched.image(for: key("b")))
	}

	@Test
	func `Drops images when the limit gets smaller`() async throws {
		let image = try await makeImage()
		let sut = SystemImageMemoryCache(limit: .max)
		sut.insert(image, for: key("a"))

		sut.limit = image.cgImage.bytesPerRow * image.height - 1

		#expect(sut.image(for: key("a")) == nil)
		#expect(sut.limit == image.cgImage.bytesPerRow * image.height - 1)
	}

	@Test
	func `Keeps nothing with a limit of zero`() async throws {
		let image = try await makeImage()
		let sut = SystemImageMemoryCache(limit: 0)

		sut.insert(image, for: key("a"))

		#expect(sut.image(for: key("a")) == nil)
		#expect(sut.limit == 0)
	}

	@Test
	func `Counts the data that an animated image keeps`() async throws {
		let data = try TestImage.animatedData([.red, .green], delays: [0.1, 0.1])
		let image = try await ImageDecoder.decode(data)
		let sut = SystemImageMemoryCache(limit: image.cgImage.bytesPerRow * image.height + data.count - 1)

		sut.insert(image, for: key("a"))

		#expect(sut.image(for: key("a")) == nil)
	}

	private func makeImage() async throws -> DecodedImage {
		try await ImageDecoder.decode(TestImage.data(width: 40, height: 20))
	}

	private func key(_ name: String) -> ImageKey {
		ImageKey(loader: URLSessionImageDataLoader(session: .shared), request: ImageRequest(url: URL(filePath: "/\(name)"), targetSize: nil))
	}
}
