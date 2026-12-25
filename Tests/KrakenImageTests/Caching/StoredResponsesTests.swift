//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct StoredResponsesTests {
	enum End: CaseIterable {
		case success
		case failure
		case cancellation
	}

	private let folder = DiskCacheFolder()
	private let url: URL
	private let otherURL: URL

	/// `URLCache` keeps no file URL on disk.
	init() throws {
		url = try #require(URL(string: "https://example.com/any"))
		otherURL = try #require(URL(string: "https://example.com/other"))
	}

	@Test(arguments: End.allCases)
	func `A response that arrives after the cache is cleared does not stay on disk`(end: End) async throws {
		let cache = ImageCache(diskCache: folder.cache)
		let loader = ImageDataLoaderSpy()
		let load = await startLoad(with: loader, in: cache)
		try #require(await loader.wait(for: .started(url)))

		cache.removeAll()
		// URLSession stores the response before it delivers it, under the URL after its redirects.
		try await folder.store(otherURL)
		switch end {
		case .success:
			try loader.complete(with: TestImage.data())
			_ = try await load.value

		case .failure:
			loader.complete(with: ImageLoadingError.emptyData)
			await #expect(throws: ImageLoadingError.emptyData) { try await load.value }

		case .cancellation:
			load.cancel()
			try #require(await loader.wait(for: .cancelled(url)))
			loader.complete(with: CancellationError())
		}

		#expect(await folder.waitUntilRemoved(otherURL))
	}

	@Test
	func `Ignores the stored responses until the loads from before a clear end`() async throws {
		let cache = ImageCache(diskCache: nil) { ForgetfulMemoryCache() }
		let oldLoader = ImageDataLoaderSpy()
		let oldLoad = await startLoad(with: oldLoader, in: cache)
		try #require(await oldLoader.wait(for: .started(url)))
		let loader = try HTTPCachingRecorder(data: TestImage.data())
		let pipeline = ImagePipeline(loader: loader, cache: cache)

		cache.removeAll()
		_ = try await pipeline.image(for: request)
		_ = try await pipeline.image(for: request)
		#expect(loader.recorded == [.reload, .reload])

		try oldLoader.complete(with: TestImage.data())
		_ = try await oldLoad.value
		_ = try await pipeline.image(for: request)
		_ = try await pipeline.image(for: request)
		#expect(loader.recorded.suffix(2) == [.reload, .standard])
	}

	@Test(arguments: [nil, Data("not-an-image".utf8)])
	func `A failed load removes its response from disk and no other`(invalidData: Data?) async throws {
		let loader = ImageDataLoaderSpy()
		try await folder.store(url)
		try await folder.store(otherURL)
		let load = await startLoad(with: loader, in: ImageCache(diskCache: folder.cache))
		try #require(await loader.wait(for: .started(url)))

		if let invalidData {
			loader.complete(with: invalidData)
		} else {
			loader.complete(with: ImageLoadingError.unexpectedStatusCode(404))
		}
		await #expect(throws: ImageLoadingError.self) { try await load.value }

		#expect(await folder.waitUntilRemoved(url))
		#expect(folder.contains(otherURL))
	}

	@Test
	func `A connection failure keeps the stored response`() async throws {
		let cache = ImageCache(diskCache: folder.cache)
		let loader = HTTPCachingRecorder()
		try await folder.store(url)
		try await folder.store(otherURL)

		loader.error = ImageLoadingError.connectionFailed(.notConnectedToInternet)
		_ = try? await ImagePipeline(loader: loader, cache: cache).image(for: request)
		// The removal of the other response ends after an earlier one.
		loader.error = ImageLoadingError.unexpectedStatusCode(404)
		_ = try? await ImagePipeline(loader: loader, cache: cache).image(for: ImageRequest(url: otherURL, targetSize: nil))
		try #require(await folder.waitUntilRemoved(otherURL))

		#expect(folder.contains(url))
	}

	@Test(arguments: [404, 200])
	func `A failed load after a redirect removes the response of the last URL`(status: Int) async throws {
		let response = URLProtocolStub.Response.http(status: status, data: Data("not-an-image".utf8), finalURL: otherURL)
		let (url, _) = try URLProtocolStub.makeURL(responding: response)
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [URLProtocolStub.self]
		let loader = URLSessionImageDataLoader(session: URLSession(configuration: configuration))
		try await folder.store(otherURL)

		let pipeline = ImagePipeline(loader: loader, cache: ImageCache(diskCache: folder.cache))
		await #expect(throws: ImageLoadingError.self) {
			try await pipeline.image(for: ImageRequest(url: url, targetSize: nil))
		}

		#expect(await folder.waitUntilRemoved(otherURL))
	}

	private var request: ImageRequest {
		ImageRequest(url: url, targetSize: nil)
	}

	private func startLoad(with loader: any ImageDataLoader, in cache: ImageCache) async -> TestTask<CGImage> {
		let request = request
		return await startWaiting { try await ImagePipeline(loader: loader, cache: cache).image(for: request) }
	}
}
