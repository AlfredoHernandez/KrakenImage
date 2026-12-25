//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RemoteImageModelCacheTests {
	private let url = URL(filePath: "/any")

	@Test
	func `Shows a cached image before its load starts`() async throws {
		let pipeline = try makePipeline()
		let image = try await pipeline.image(for: request())

		let sut = RemoteImageModel()

		#expect(shownImage(of: sut, for: request(), in: pipeline) === image)
	}

	@Test
	func `Keeps a cached image that it showed after the cache is cleared`() async throws {
		let cache = ImageCache()
		let pipeline = try makePipeline(cache: cache)
		let image = try await pipeline.image(for: request())
		let sut = RemoteImageModel()

		await sut.load(request(), with: pipeline)
		cache.removeAll()

		#expect(shownImage(of: sut, for: request(), in: pipeline) === image)
	}

	@Test
	func `Shows a cached image with more pixels before the load for a bigger size starts`() async throws {
		let pipeline = try makePipeline()
		let (small, big) = (request(PixelSize(width: 100, height: 50)), request(PixelSize(width: 200, height: 100)))
		let sut = RemoteImageModel()
		await sut.load(small, with: pipeline)
		try #require(shownImage(of: sut, for: big, in: pipeline)?.width == 100)

		_ = try await pipeline.image(for: big)

		#expect(shownImage(of: sut, for: big, in: pipeline)?.width == 200)
		#expect(shownImage(of: sut, for: small, in: pipeline)?.width == 100)
	}

	@Test
	func `Shows the failure until a retry, and then the cached image at once`() async throws {
		let loader = ImageDataLoaderSpy()
		let pipeline = ImagePipeline(loader: loader, cache: ImageCache())
		let sut = RemoteImageModel()
		let request = request()
		let failed = await startWaiting { await sut.load(request, with: pipeline) }
		try #require(await loader.wait(for: .started(url)))
		loader.complete(with: ImageLoadingError.emptyData)
		try await failed.value
		let otherLoad = await startWaiting { try await pipeline.image(for: request) }
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: TestImage.data())
		let image = try await otherLoad.value

		#expect(isFailed(sut, for: request, in: pipeline))
		sut.retry()

		#expect(shownImage(of: sut, for: request, in: pipeline) === image)
	}

	@Test
	func `The failure of a loader does not hide the cached image of a different one`() async throws {
		let cache = ImageCache()
		let failing = ImagePipeline(loader: ImageDataLoaderStub(data: Data()), cache: cache)
		let pipeline = try makePipeline(cache: cache)
		let image = try await pipeline.image(for: request())
		let sut = RemoteImageModel()

		await sut.load(request(), with: failing)

		#expect(isFailed(sut, for: request(), in: failing))
		#expect(shownImage(of: sut, for: request(), in: pipeline) === image)
	}

	private func makePipeline(cache: ImageCache = ImageCache()) throws -> ImagePipeline {
		try ImagePipeline(loader: ImageDataLoaderStub(data: TestImage.data(width: 400, height: 200)), cache: cache)
	}

	private func request(_ targetSize: PixelSize? = nil) -> ImageRequest {
		ImageRequest(url: url, targetSize: targetSize)
	}

	private func shownImage(of sut: RemoteImageModel, for request: ImageRequest, in pipeline: ImagePipeline) -> DecodedImage? {
		guard case let .loaded(image) = sut.state(for: request, in: pipeline) else { return nil }
		return image
	}

	private func isFailed(_ sut: RemoteImageModel, for request: ImageRequest, in pipeline: ImagePipeline) -> Bool {
		if case .failed = sut.state(for: request, in: pipeline) {
			true
		} else {
			false
		}
	}
}
