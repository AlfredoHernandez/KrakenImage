//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct CacheKeyTests {
	private let oldURL: URL
	private let newURL: URL

	init() throws {
		oldURL = try #require(URL(string: "https://example.com/photo?signature=old"))
		newURL = try #require(URL(string: "https://example.com/photo?signature=new"))
	}

	@Test
	func `Finds the image of a URL with another signature`() async throws {
		let (sut, spy) = makeSUT()

		let image = try await loadImage(from: oldURL, on: sut, spy: spy)

		#expect(sut.cachedImage(for: request(newURL)) === image)
		#expect(try await sut.image(for: request(newURL)) === image)
		#expect(spy.requestedURLs == [oldURL])
	}

	@Test
	func `Without a key of its own, a loader finds only the same URL`() async throws {
		let loader = try ImageDataLoaderStub(data: TestImage.data())
		let sut = ImagePipeline(loader: loader, cache: ImageCache())

		_ = try await sut.image(for: request(oldURL))

		#expect(sut.cachedImage(for: request(oldURL)) != nil)
		#expect(sut.cachedImage(for: request(newURL)) == nil)
	}

	@Test
	func `Removes the image that loaded with another signature`() async throws {
		let cache = ImageCache()
		let (sut, spy) = makeSUT(cache: cache)
		try await loadImage(from: oldURL, on: sut, spy: spy)

		cache.removeImage(for: newURL, loader: sut.loader)

		#expect(sut.cachedImage(for: request(oldURL)) == nil)
	}

	@Test
	func `A removal stops a load with another signature from keeping its image`() async throws {
		let cache = ImageCache()
		let (sut, spy) = makeSUT(cache: cache)
		let request = request(oldURL)
		let load = await startWaiting { try await sut.image(for: request) }
		try #require(await spy.wait(for: .started(oldURL)))

		cache.removeImage(for: newURL, loader: sut.loader)
		try spy.complete(with: TestImage.data())
		_ = try await load.value

		#expect(sut.cachedImage(for: request) == nil)
	}

	@Test
	func `A view keeps its image when the signature changes, also without a cache`() async throws {
		let (_, spy) = makeSUT()
		let pipeline = ImagePipeline(loader: SignedImageDataLoader(loader: spy), cache: nil)
		let sut = RemoteImageModel()
		let (oldRequest, newRequest) = (request(oldURL), request(newURL))
		let load = await startWaiting { await sut.load(oldRequest, with: pipeline) }
		try #require(await spy.wait(for: .started(oldURL)))
		try spy.complete(with: TestImage.data())
		try await load.value

		let isLoaded = if case .loaded = sut.state(for: newRequest, in: pipeline) {
			true
		} else {
			false
		}

		#expect(isLoaded)
	}

	@Test
	func `A view loads again with a new signature after a failure`() async throws {
		let (pipeline, spy) = makeSUT()
		let sut = RemoteImageModel()
		let (oldRequest, newRequest) = (request(oldURL), request(newURL))
		let failedLoad = await startWaiting { await sut.load(oldRequest, with: pipeline) }
		try #require(await spy.wait(for: .started(oldURL)))
		spy.complete(with: ImageLoadingError.unexpectedStatusCode(403))
		try await failedLoad.value

		let isLoading = if case .loading = sut.state(for: newRequest, in: pipeline) {
			true
		} else {
			false
		}

		#expect(isLoading)
		#expect(pipeline.key(for: oldRequest) != pipeline.key(for: newRequest))
	}

	@Test
	func `A view loads again when the loader and the signature change together`() async throws {
		let (oldPipeline, spy) = makeSUT()
		let (newPipeline, _) = makeSUT()
		let sut = RemoteImageModel()
		let oldRequest = request(oldURL)
		let load = await startWaiting { await sut.load(oldRequest, with: oldPipeline) }
		try #require(await spy.wait(for: .started(oldURL)))
		try spy.complete(with: TestImage.data())
		try await load.value

		let isLoading = if case .loading = sut.state(for: request(newURL), in: newPipeline) {
			true
		} else {
			false
		}

		#expect(isLoading)
	}

	@Test
	func `A failed signature does not stop the load of another one`() async throws {
		let (sut, spy) = makeSUT()
		let (oldRequest, newRequest) = (request(oldURL), request(newURL))
		let oldLoad = await startWaiting { try await sut.image(for: oldRequest) }
		let newLoad = await startWaiting { try await sut.image(for: newRequest) }
		try #require(await spy.wait(forAll: [.started(oldURL), .started(newURL)]))
		let oldIndex = try #require(spy.requestedURLs.firstIndex(of: oldURL))

		spy.complete(at: oldIndex, with: ImageLoadingError.unexpectedStatusCode(403))
		try spy.complete(at: 1 - oldIndex, with: TestImage.data())

		await #expect(throws: ImageLoadingError.self) { try await oldLoad.value }
		_ = try await newLoad.value
	}

	@Test
	func `After a removal, a load does not join the one that ran before with another signature`() async throws {
		let cache = ImageCache()
		let (sut, spy) = makeSUT(cache: cache)
		let request = request(oldURL)
		let oldLoad = await startWaiting { try await sut.image(for: request) }
		try #require(await spy.wait(for: .started(oldURL)))

		cache.removeImage(for: newURL, loader: sut.loader)
		let newLoad = await startWaiting { try await sut.image(for: request) }

		try #require(await spy.wait(for: .started(oldURL)))
		try spy.complete(at: 0, with: TestImage.data())
		try spy.complete(at: 1, with: TestImage.data())
		_ = try await oldLoad.value
		_ = try await newLoad.value
	}

	private func makeSUT(cache: ImageCache = ImageCache()) -> (sut: ImagePipeline, spy: ImageDataLoaderSpy) {
		let spy = ImageDataLoaderSpy()
		return (ImagePipeline(loader: SignedImageDataLoader(loader: spy), cache: cache), spy)
	}

	private func request(_ url: URL) -> ImageRequest {
		ImageRequest(url: url, targetSize: nil)
	}

	@discardableResult
	private func loadImage(from url: URL, on sut: ImagePipeline, spy: ImageDataLoaderSpy) async throws -> DecodedImage {
		let request = request(url)
		let load = await startWaiting { try await sut.image(for: request) }
		try #require(await spy.wait(for: .started(url)))
		try spy.complete(with: TestImage.data())
		return try await load.value
	}
}

private struct SignedImageDataLoader: ImageDataLoader {
	let loader: ImageDataLoaderSpy

	func data(from url: URL) async throws -> Data {
		try await loader.data(from: url)
	}

	func cacheKey(for url: URL) -> URL {
		var components = URLComponents(url: url, resolvingAgainstBaseURL: true)
		components?.query = nil
		return components?.url ?? url
	}
}
