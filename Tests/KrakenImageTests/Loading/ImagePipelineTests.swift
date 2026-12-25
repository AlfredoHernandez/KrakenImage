//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImagePipelineTests {
	private let url = URL(filePath: "/any")
	private let smallSize = PixelSize(width: 100, height: 50)
	private let bigSize = PixelSize(width: 200, height: 100)

	@Test
	func `Has no cached image before a load`() {
		let (sut, _) = makeSUT()

		#expect(sut.cachedImage(for: request()) == nil)
	}

	@Test
	func `Keeps the loaded image and delivers it again without a download`() async throws {
		let (sut, loader) = makeSUT()

		let image = try await loadImage(on: sut, loader: loader)

		#expect(sut.cachedImage(for: request()) === image)
		try #require(sut.cachedImage(for: request()) != nil)
		#expect(try await sut.image(for: request()) === image)
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Does not deliver a smaller cached image for a bigger size`() async throws {
		let (sut, loader) = makeSUT()

		try await loadImage(targetSize: smallSize, on: sut, loader: loader)

		#expect(sut.cachedImage(for: request(smallSize))?.width == 100)
		#expect(sut.cachedImage(for: request(bigSize)) == nil)
		#expect(sut.cachedImage(for: request()) == nil)
	}

	@Test
	func `Keeps a new image that is smaller on the server than the cached one`() async throws {
		let (sut, loader) = makeSUT()
		try await loadImage(targetSize: smallSize, on: sut, loader: loader)

		let load = await startLoad(bigSize, on: sut)
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: imageData(width: 80))
		try await #require(load.value.width == 80)

		#expect(sut.cachedImage(for: request(bigSize))?.width == 80)
	}

	@Test(arguments: [nil, PixelSize(width: 1000, height: 1000)])
	func `Delivers a cached image at its full size for any size`(targetSize: PixelSize?) async throws {
		let (sut, loader) = makeSUT()

		try await loadImage(targetSize: targetSize, on: sut, loader: loader)

		for size in [nil, smallSize, PixelSize(width: 2000, height: 2000)] {
			#expect(sut.cachedImage(for: request(size))?.width == 400)
		}
	}

	@Test
	func `Loads of one size share the download and the decoded image`() async throws {
		let (sut, loader) = makeSUT()
		let loads = await [startLoad(smallSize, on: sut), startLoad(smallSize, on: sut)]
		try #require(await loader.wait(for: .started(url)))
		try #require(loader.requestedURLs.count == 1)

		try loader.complete(with: imageData())

		let images = try await [loads[0].value, loads[1].value]
		#expect(images[0] === images[1])
	}

	@Test
	func `Loads of different sizes share the download`() async throws {
		let (sut, loader) = makeSUT()
		let loads = await [startLoad(smallSize, on: sut), startLoad(bigSize, on: sut)]
		try #require(await loader.wait(for: .started(url)))
		try #require(loader.requestedURLs.count == 1)

		try loader.complete(with: imageData())

		#expect(try await loads[0].value.width == 100)
		#expect(try await loads[1].value.width == 200)
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Cancels the download when the loads of every size are cancelled`() async throws {
		let (sut, loader) = makeSUT()
		let loads = await [startLoad(smallSize, on: sut), startLoad(bigSize, on: sut)]
		try #require(await loader.wait(for: .started(url)))
		try #require(loader.requestedURLs.count == 1)

		loads[0].cancel()
		await #expect(throws: CancellationError.self) { try await loads[0].value }
		loads[1].cancel()
		await #expect(throws: CancellationError.self) { try await loads[1].value }

		#expect(await loader.wait(for: .cancelled(url)))
		loader.complete(with: CancellationError())
	}

	@Test
	func `The download goes on when a load of another size replaces the only one`() async throws {
		let (sut, loader) = makeSUT()
		let old = await startLoad(smallSize, on: sut)
		try #require(await loader.wait(for: .started(url)))

		old.cancel()
		let new = await startLoad(bigSize, on: sut)

		try #require(loader.requestedURLs.count == 1)
		await #expect(throws: CancellationError.self) { try await old.value }
		try loader.complete(with: imageData())
		#expect(try await new.value.width == 200)
		#expect(loader.requestedURLs == [url])
		loader.finishEvents()
		#expect(await !loader.wait(for: .cancelled(url)))
	}

	@Test(arguments: [nil, Data("not-an-image".utf8)])
	func `Does not keep a failure, so the next load downloads again`(invalidData: Data?) async throws {
		let (sut, loader) = makeSUT()
		let failed = await startLoad(on: sut)
		try #require(await loader.wait(for: .started(url)))
		if let invalidData {
			loader.complete(with: invalidData)
		} else {
			loader.complete(with: ImageLoadingError.unexpectedStatusCode(404))
		}
		await #expect(throws: ImageLoadingError.self) { try await failed.value }
		#expect(sut.cachedImage(for: request()) == nil)

		let retried = await startLoad(on: sut)
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: imageData())

		#expect(try await retried.value.width == 400)
	}

	@Test
	func `Two loaders do not share images or downloads`() async throws {
		let cache = ImageCache()
		let (sut, loader) = makeSUT(cache: cache)
		let (other, otherLoader) = makeSUT(cache: cache)
		let load = await startLoad(on: sut)
		let otherLoad = await startLoad(on: other)
		try #require(await loader.wait(for: .started(url)))
		try #require(await otherLoader.wait(for: .started(url)))

		try loader.complete(with: imageData())
		_ = try await load.value

		#expect(sut.cachedImage(for: request())?.width == 400)
		#expect(other.cachedImage(for: request()) == nil)
		try otherLoader.complete(with: imageData(width: 40))
		#expect(try await otherLoad.value.width == 40)
		#expect(sut.cachedImage(for: request())?.width == 400)
	}

	@Test
	func `Equal loaders share images`() async throws {
		let cache = ImageCache()
		let data = try imageData()
		let sut = ImagePipeline(loader: ImageDataLoaderStub(data: data), cache: cache)

		let image = try await sut.image(for: request())

		let equal = ImagePipeline(loader: ImageDataLoaderStub(data: data), cache: cache)
		let different = try ImagePipeline(loader: ImageDataLoaderStub(data: imageData(width: 40)), cache: cache)
		try #require(equal.cachedImage(for: request()) != nil)
		#expect(equal.cachedImage(for: request()) === image)
		#expect(different.cachedImage(for: request()) == nil)
	}

	@Test
	func `Keeps and shares nothing without a cache`() async throws {
		let loader = ImageDataLoaderSpy()
		let sut = ImagePipeline(loader: loader, cache: nil)
		let loads = await [startLoad(on: sut), startLoad(on: sut)]
		try #require(await loader.wait(for: .started(url)))
		try #require(await loader.wait(for: .started(url)))

		for (index, load) in loads.enumerated() {
			try loader.complete(at: index, with: imageData())
			_ = try await load.value
		}

		#expect(sut.cachedImage(for: request()) == nil)
	}

	private func makeSUT(cache: ImageCache = ImageCache()) -> (sut: ImagePipeline, loader: ImageDataLoaderSpy) {
		let loader = ImageDataLoaderSpy()
		return (ImagePipeline(loader: loader, cache: cache), loader)
	}

	private func request(_ targetSize: PixelSize? = nil) -> ImageRequest {
		ImageRequest(url: url, targetSize: targetSize)
	}

	private func startLoad(_ targetSize: PixelSize? = nil, on sut: ImagePipeline) async -> TestTask<DecodedImage> {
		let request = request(targetSize)
		return await startWaiting { try await sut.image(for: request) }
	}

	@discardableResult
	private func loadImage(targetSize: PixelSize? = nil, on sut: ImagePipeline, loader: ImageDataLoaderSpy) async throws -> DecodedImage {
		let load = await startLoad(targetSize, on: sut)
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: imageData())
		return try await load.value
	}

	private func imageData(width: Int = 400) throws -> Data {
		try TestImage.data(width: width, height: width / 2)
	}
}
