//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import os
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImageCacheTests {
	@Test
	func `Removes the images in memory and the responses on disk`() async throws {
		let diskCache = URLCacheSpy()
		let sut = ImageCache(diskCache: diskCache)
		let pipeline = try ImagePipeline(loader: ImageDataLoaderStub(data: TestImage.data()), cache: sut)
		_ = try await pipeline.image(for: request("a"))
		try #require(pipeline.cachedImage(for: request("a")) != nil)

		sut.removeAll()

		#expect(pipeline.cachedImage(for: request("a")) == nil)
		#expect(diskCache.removals.withLock { $0 } == 1)
	}

	@Test
	func `A connection failure keeps the stored response`() async {
		let diskCache = URLCacheSpy()
		let loader = HTTPCachingRecorder()
		let pipeline = ImagePipeline(loader: loader, cache: ImageCache(diskCache: diskCache))

		loader.error = ImageLoadingError.connectionFailed(.notConnectedToInternet)
		_ = try? await pipeline.image(for: request("offline"))
		loader.error = ImageLoadingError.unexpectedStatusCode(404)
		_ = try? await pipeline.image(for: request("missing"))

		#expect(diskCache.removedURLs.withLock { $0 } == [request("missing").url])
	}

	@Test
	func `A load that runs while the cache is cleared delivers its image but does not keep or share it`() async throws {
		let sut = ImageCache()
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
		let sut = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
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

	@Test(arguments: [CancellationError(), ImageLoadingError.connectionFailed(.notConnectedToInternet)] as [any Error])
	func `Still follows the HTTP cache headers after a load that got no response`(error: any Error) async throws {
		let loader = HTTPCachingRecorder()
		let pipeline = ImagePipeline(loader: loader, cache: ImageCache())
		loader.error = error
		await #expect(throws: (any Error).self) { try await pipeline.image(for: request("a")) }

		loader.error = nil
		loader.data = try TestImage.data()
		_ = try await pipeline.image(for: request("a"))

		#expect(loader.recorded == [.standard, .standard])
	}

	@Test
	func `Turns the HTTP cache off without an image cache`() async throws {
		let loader = HTTPCachingRecorder()
		loader.data = try TestImage.data()

		_ = try await ImagePipeline(loader: loader, cache: nil).image(for: request("a"))

		#expect(loader.recorded == [.off])
	}

	private func request(_ name: String) -> ImageRequest {
		ImageRequest(url: URL(filePath: "/\(name)"), targetSize: nil)
	}
}

private final class URLCacheSpy: URLCache, @unchecked Sendable {
	let removals = OSAllocatedUnfairLock(initialState: 0)
	let removedURLs = OSAllocatedUnfairLock(initialState: [URL?]())

	override func removeAllCachedResponses() {
		removals.withLock { $0 += 1 }
	}

	override func removeCachedResponse(for request: URLRequest) {
		removedURLs.withLock { $0.append(request.url) }
	}
}
