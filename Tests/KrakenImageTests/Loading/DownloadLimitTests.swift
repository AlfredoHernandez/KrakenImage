//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Testing

@Suite(.timeLimit(.minutes(1)))
struct DownloadLimitTests {
	@Test
	func `Delivers a file as large as the limit`() async throws {
		let data = Data("0123456789".utf8)
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: data))

		#expect(try await makeSUT(limit: 10).data(from: url) == data)
	}

	@Test
	func `Throws when a complete file is larger than the limit`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data(count: 11)))

		await #expect(throws: ImageLoadingError.tooManyBytes) {
			try await makeSUT(limit: 10).data(from: url)
		}
	}

	@Test(arguments: [
		URLProtocolStub.Response.endless(data: Data(count: 1001)),
		.endless(data: Data(count: 600), declaredLength: 1001),
	])
	func `Stops the download without waiting for its end`(response: URLProtocolStub.Response) async throws {
		let (url, events) = try URLProtocolStub.makeURL(responding: response)
		let sut = makeSUT(limit: 1000)

		let load = await startWaiting { try await sut.data(from: url) }

		await #expect(throws: ImageLoadingError.tooManyBytes) { try await load.value }
		#expect(await events.contains { $0 == .stopped })
	}

	@Test
	func `Throws the status code of an error page that is larger than the limit`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 404, data: Data(count: 11)))

		await #expect(throws: ImageLoadingError.unexpectedStatusCode(404)) {
			try await makeSUT(limit: 10).data(from: url)
		}
	}

	@Test
	func `Throws the URL error code when the connection fails`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .failure(URLError(.timedOut)))

		await #expect(throws: ImageLoadingError.connectionFailed(.timedOut)) {
			try await makeSUT(limit: 10).data(from: url)
		}
	}

	@Test
	func `Cancels the request when its task is cancelled`() async throws {
		let (url, events) = try URLProtocolStub.makeURL(responding: .pending)
		let sut = makeSUT(limit: 10)
		let load = await startWaiting { try await sut.data(from: url) }
		var requestEvents = events.makeAsyncIterator()
		try #require(await requestEvents.next() == .started)

		load.cancel()

		await #expect(throws: CancellationError.self) { try await load.value }
		#expect(await requestEvents.next() == .stopped)
	}

	@Test
	func `Throws cancellation when the task is already cancelled`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .pending)
		let sut = makeSUT(limit: 10)

		let load = await startWaiting {
			withUnsafeCurrentTask { $0?.cancel() }
			return try await sut.data(from: url)
		}

		await #expect(throws: CancellationError.self) { try await load.value }
	}

	@Test
	func `The limit also counts for a file URL`() async throws {
		let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
		try Data(count: 11).write(to: url)
		defer { try? FileManager.default.removeItem(at: url) }

		await #expect(throws: ImageLoadingError.tooManyBytes) {
			try await makeSUT(limit: 10).data(from: url)
		}
	}

	@Test
	func `The limit also counts for a file that is already on disk`() async throws {
		let folder = DiskCacheFolder()
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data(count: 11)))
		let lifetime = DiskLifetime(duration: .seconds(100), cache: folder.cache) { Date(timeIntervalSince1970: 0) }

		try await DiskLifetime.$current.withValue(lifetime) {
			_ = try await makeSUT(limit: nil, cache: folder.cache).data(from: url)
			await #expect(throws: ImageLoadingError.tooManyBytes) {
				try await makeSUT(limit: 10, cache: folder.cache).data(from: url)
			}
		}

		#expect(URLProtocolStub.requests(for: url).count == 1)
	}

	@Test
	func `The limit also counts for an old file that the server says did not change`() async throws {
		let folder = DiskCacheFolder()
		let (url, _) = try URLProtocolStub.makeURL(responding: .tagged("v1", data: Data(count: 11)))
		let lifetime = DiskLifetime(duration: .zero, cache: folder.cache) { Date(timeIntervalSince1970: 0) }

		try await DiskLifetime.$current.withValue(lifetime) {
			_ = try await makeSUT(limit: nil, cache: folder.cache).data(from: url)
			await #expect(throws: ImageLoadingError.tooManyBytes) {
				try await makeSUT(limit: 10, cache: folder.cache).data(from: url)
			}
		}

		#expect(URLProtocolStub.knownTags(for: url) == [nil, "v1"])
	}

	@Test
	@MainActor
	func `A file that is too large stays on disk for a loader without the limit`() async throws {
		let folder = DiskCacheFolder()
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: TestImage.data()))
		let cache = ImageCache(diskCache: folder.cache) { ForgetfulMemoryCache() }
		cache.diskLifetime = .seconds(1000)
		let unlimited = makeSUT(limit: nil, cache: folder.cache)
		_ = try await cache.image(from: url, loader: unlimited)

		await #expect(throws: ImageLoadingError.tooManyBytes) {
			try await cache.image(from: url, loader: makeSUT(limit: 10, cache: folder.cache))
		}
		_ = try await cache.image(from: url, loader: unlimited)

		#expect(URLProtocolStub.requests(for: url).count == 1)
	}

	private func makeSUT(limit: Int?, cache: URLCache? = nil) -> URLSessionImageDataLoader {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [URLProtocolStub.self]
		configuration.urlCache = cache
		return URLSessionImageDataLoader(session: URLSession(configuration: configuration), downloadLimit: limit)
	}
}
