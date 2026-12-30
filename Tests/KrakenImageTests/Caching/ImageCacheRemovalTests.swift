//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImageCacheRemovalTests {
	private let folder = DiskCacheFolder()
	private let url: URL
	private let otherURL: URL

	init() throws {
		url = try #require(URL(string: "https://example.com/any"))
		otherURL = try #require(URL(string: "https://example.com/other"))
	}

	@Test
	func `Removes only the image of its URL from the memory and the disk`() async throws {
		let sut = ImageCache(diskCache: folder.cache)
		let pipeline = try ImagePipeline(loader: ImageDataLoaderStub(data: TestImage.data()), cache: sut)
		for url in [url, otherURL] {
			_ = try await pipeline.image(for: request(url))
			try await folder.store(url)
		}

		sut.removeImage(for: url, loader: pipeline.loader)

		#expect(pipeline.cachedImage(for: request(url)) == nil)
		#expect(pipeline.cachedImage(for: request(otherURL)) != nil)
		#expect(await folder.waitUntilRemoved(url))
		#expect(folder.contains(otherURL))
	}

	@Test
	func `Keeps the image of another loader in memory`() async throws {
		let sut = ImageCache()
		let pipeline = try ImagePipeline(loader: ImageDataLoaderStub(data: TestImage.data()), cache: sut)
		_ = try await pipeline.image(for: request(url))

		sut.removeImage(for: url)

		#expect(pipeline.cachedImage(for: request(url)) != nil)
	}

	@Test
	func `The next load ignores the stored response, and the ones after it do not`() async throws {
		let sut = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
		let loader = try HTTPCachingRecorder(data: TestImage.data())
		let pipeline = ImagePipeline(loader: loader, cache: sut)
		_ = try await pipeline.image(for: request(url))

		sut.removeImage(for: url, loader: loader)

		for url in [otherURL, url, url] {
			_ = try await pipeline.image(for: request(url))
		}
		#expect(loader.recorded == [.standard, .standard, .reload, .standard])
	}

	@Test
	func `A load that runs during the removal delivers its image but does not keep or share it`() async throws {
		let sut = ImageCache()
		let loader = ImageDataLoaderSpy()
		let pipeline = ImagePipeline(loader: loader, cache: sut)
		let request = request(url, targetSize: PixelSize(width: 10, height: 10))
		let load = await startWaiting { try await pipeline.image(for: request) }
		try #require(await loader.wait(for: .started(url)))

		sut.removeImage(for: url, loader: loader)
		let newLoad = await startWaiting { try await pipeline.image(for: request) }

		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 0, with: TestImage.data(width: 8))
		#expect(try await load.value.width == 8)
		#expect(pipeline.cachedImage(for: request) == nil)
		try loader.complete(at: 1, with: TestImage.data(width: 6))
		#expect(try await newLoad.value.width == 6)
		#expect(pipeline.cachedImage(for: request)?.width == 6)
	}

	@Test
	func `A response that arrives after the removal does not stay on disk`() async throws {
		let sut = ImageCache(diskCache: folder.cache)
		let loader = ImageDataLoaderSpy()
		let pipeline = ImagePipeline(loader: loader, cache: sut)
		let request = request(url)
		let load = await startWaiting { try await pipeline.image(for: request) }
		try #require(await loader.wait(for: .started(url)))

		sut.removeImage(for: url, loader: loader)
		try await folder.store(url)
		try await folder.store(otherURL)
		try loader.complete(with: TestImage.data())
		_ = try await load.value

		#expect(await folder.waitUntilRemoved(url))
		#expect(folder.contains(otherURL))
	}

	@Test
	func `Ignores the stored response until the load from before the removal ends`() async throws {
		let sut = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
		let oldLoader = ImageDataLoaderSpy()
		let oldPipeline = ImagePipeline(loader: oldLoader, cache: sut)
		let request = request(url)
		let oldLoad = await startWaiting { try await oldPipeline.image(for: request) }
		try #require(await oldLoader.wait(for: .started(url)))
		let loader = try HTTPCachingRecorder(data: TestImage.data())
		let pipeline = ImagePipeline(loader: loader, cache: sut)

		sut.removeImage(for: url, loader: oldLoader)
		_ = try await pipeline.image(for: request)
		_ = try await pipeline.image(for: request)
		try oldLoader.complete(with: TestImage.data())
		_ = try await oldLoad.value
		_ = try await pipeline.image(for: request)
		_ = try await pipeline.image(for: request)

		#expect(loader.recorded == [.reload, .reload, .reload, .standard])
	}

	@Test
	func `Ignores the stored response when the removal comes while its image decodes`() async throws {
		let sut = StoredResponses(cache: nil) { .now }
		let loader = HTTPCachingRecorder()
		let key = ImageKey(loader: loader, request: request(url))
		let download = try await sut.download(key)

		sut.removeResponse(for: key)
		sut.accept(download)

		_ = try await sut.download(key)
		#expect(loader.recorded == [.standard, .reload])
	}

	@Test
	func `Ignores the stored response when the old load ends while the new image decodes`() async throws {
		let sut = StoredResponses(cache: nil) { .now }
		let (oldLoader, loader) = (ImageDataLoaderSpy(), HTTPCachingRecorder())
		let oldKey = ImageKey(loader: oldLoader, request: request(url))
		let key = ImageKey(loader: loader, request: request(url))
		let oldDownload = await startWaiting { try await sut.download(oldKey) }
		try #require(await oldLoader.wait(for: .started(url)))

		sut.removeResponse(for: oldKey)
		let download = try await sut.download(key)
		oldLoader.complete(with: Data())
		_ = try await oldDownload.value
		sut.accept(download)

		_ = try await sut.download(key)
		#expect(loader.recorded == [.reload, .reload])
	}

	@Test
	func `Each loader ignores its stored response once, also after another one loaded the same URL`() async throws {
		let sut = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
		let loaders = try [HTTPCachingRecorder(data: TestImage.data()), HTTPCachingRecorder(data: TestImage.data())]
		for loader in loaders {
			sut.removeImage(for: url, loader: loader)
		}

		for loader in loaders + loaders {
			_ = try await ImagePipeline(loader: loader, cache: sut).image(for: request(url))
		}

		#expect(loaders.map(\.recorded) == [[.reload, .standard], [.reload, .standard]])
	}

	@Test
	func `Ignores the stored response again after a load that got no response`() async throws {
		let sut = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
		let loader = try HTTPCachingRecorder(data: TestImage.data())
		let pipeline = ImagePipeline(loader: loader, cache: sut)

		sut.removeImage(for: url, loader: loader)
		loader.error = ImageLoadingError.connectionFailed(.notConnectedToInternet)
		_ = try? await pipeline.image(for: request(url))
		loader.error = nil
		_ = try await pipeline.image(for: request(url))
		_ = try await pipeline.image(for: request(url))

		#expect(loader.recorded == [.reload, .reload, .standard])
	}

	@Test
	func `Does not keep the loader of a removed image after its next load`() async throws {
		let sut = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
		weak var weakLoader: HTTPCachingRecorder?
		do {
			let loader = try HTTPCachingRecorder(data: TestImage.data())
			weakLoader = loader
			sut.removeImage(for: url, loader: loader)
			_ = try await ImagePipeline(loader: loader, cache: sut).image(for: request(url))
		}

		while weakLoader != nil {
			try Task.checkCancellation()
			await Task.yield()
		}
	}

	private func request(_ url: URL, targetSize: PixelSize? = nil) -> ImageRequest {
		ImageRequest(url: url, targetSize: targetSize)
	}
}
