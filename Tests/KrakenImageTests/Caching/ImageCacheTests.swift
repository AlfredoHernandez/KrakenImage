//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImageCacheTests {
	private let imageCost = 4 * 40 * 20

	@Test
	func `Keeps an image whose bitmap has exactly the size of the limit`() async throws {
		let pipeline = try makePipeline(cache: ImageCache(memoryLimit: imageCost))

		let image = try await pipeline.image(for: request("a"))

		try #require(image.bytesPerRow * image.height == imageCost)
		#expect(pipeline.cachedImage(for: request("a")) != nil)
	}

	@Test
	func `Does not keep an image whose bitmap is larger than the limit`() async throws {
		let pipeline = try makePipeline(cache: ImageCache(memoryLimit: imageCost - 1))

		_ = try await pipeline.image(for: request("a"))

		#expect(pipeline.cachedImage(for: request("a")) == nil)
	}

	@Test
	func `Removes images when all of them are larger than the limit`() async throws {
		let pipeline = try makePipeline(cache: ImageCache(memoryLimit: imageCost * 2))
		let requests = [request("a"), request("b"), request("c")]

		for request in requests {
			_ = try await pipeline.image(for: request)
		}

		#expect(requests.count { pipeline.cachedImage(for: $0) != nil } == 2)
	}

	@Test
	func `Removes the images in memory and the responses on disk`() async throws {
		let diskCache = URLCache(memoryCapacity: 1_000_000, diskCapacity: 0)
		let sut = ImageCache(memoryLimit: .max, diskCache: diskCache)
		let pipeline = try makePipeline(cache: sut)
		_ = try await pipeline.image(for: request("a"))
		try #require(pipeline.cachedImage(for: request("a")) != nil)
		let response = CachedURLResponse(response: URLResponse(), data: Data("stored".utf8))
		diskCache.storeCachedResponse(response, for: URLRequest(url: request("a").url))
		try #require(diskCache.currentMemoryUsage > 0)

		sut.removeAll()

		#expect(pipeline.cachedImage(for: request("a")) == nil)
		#expect(diskCache.currentMemoryUsage == 0)
	}

	@Test
	func `A load that runs while the cache is cleared delivers its image but does not keep or share it`() async throws {
		let sut = ImageCache(memoryLimit: .max)
		let loader = ImageDataLoaderSpy()
		let pipeline = ImagePipeline(loader: loader, cache: sut)
		let request = request("a")
		let load = await startWaiting { try await pipeline.image(for: request) }
		try #require(await loader.wait(for: .started(request.url)))

		sut.removeAll()
		let newLoad = await startWaiting { try await pipeline.image(for: request) }

		try #require(await loader.wait(for: .started(request.url)))
		try loader.complete(at: 0, with: TestImage.data(width: 40))
		#expect(try await load.value.width == 40)
		#expect(pipeline.cachedImage(for: request) == nil)
		try loader.complete(at: 1, with: TestImage.data(width: 60))
		#expect(try await newLoad.value.width == 60)
		#expect(pipeline.cachedImage(for: request)?.width == 60)
	}

	@Test
	func `Follows the HTTP cache headers until a load fails or the cache is cleared`() async throws {
		let sut = ImageCache(memoryLimit: 1)
		let loader = HTTPCachingRecorder()
		let pipeline = ImagePipeline(loader: loader, cache: sut)

		loader.data = try TestImage.data()
		_ = try await pipeline.image(for: request("a"))
		loader.data = Data("not-an-image".utf8)
		_ = try? await pipeline.image(for: request("a"))
		loader.data = try TestImage.data()
		_ = try await pipeline.image(for: request("a"))
		_ = try await pipeline.image(for: request("a"))
		#expect(loader.recorded == [.standard, .standard, .reload, .standard])

		sut.removeAll()
		_ = try await pipeline.image(for: request("a"))
		_ = try await pipeline.image(for: request("a"))
		#expect(loader.recorded.suffix(2) == [.reload, .standard])
	}

	@Test
	func `Turns the HTTP cache off without an image cache`() async throws {
		let loader = HTTPCachingRecorder()
		loader.data = try TestImage.data()

		_ = try await ImagePipeline(loader: loader, cache: nil).image(for: request("a"))

		#expect(loader.recorded == [.off])
	}

	private func makePipeline(cache: ImageCache) throws -> ImagePipeline {
		try ImagePipeline(loader: ImageDataLoaderStub(data: TestImage.data(width: 40, height: 20)), cache: cache)
	}

	private func request(_ name: String) -> ImageRequest {
		ImageRequest(url: URL(filePath: "/\(name)"), targetSize: nil)
	}
}

@MainActor
private final class HTTPCachingRecorder: ImageDataLoader {
	var data = Data()
	private(set) var recorded = [HTTPCaching]()

	func data(from _: URL) async throws -> Data {
		recorded.append(HTTPCaching.current)
		return data
	}
}
