//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import os
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct DiskLifetimeTests {
	private struct WrappingLoader: ImageDataLoader {
		let loader: URLSessionImageDataLoader
		let wrappedURL: URL

		func data(from _: URL) async throws -> Data {
			try await loader.data(from: wrappedURL)
		}
	}

	/// Its data arrives, and is on disk, before the test lets the load end.
	private struct LoaderWithLateEnd: ImageDataLoader {
		let loader: URLSessionImageDataLoader
		let end: ImageDataLoaderSpy

		func data(from url: URL) async throws -> Data {
			let data = try await loader.data(from: url)
			_ = try await end.data(from: url)
			return data
		}
	}

	enum Removal: CaseIterable {
		case image
		case all
	}

	private final class FailingProtocol: URLProtocol {
		override class func canInit(with _: URLRequest) -> Bool {
			true
		}

		override class func canonicalRequest(for request: URLRequest) -> URLRequest {
			request
		}

		override func startLoading() {
			client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
		}

		override func stopLoading() {}
	}

	private let folder = DiskCacheFolder()
	private let loader: URLSessionImageDataLoader
	private let date = OSAllocatedUnfairLock(initialState: Date(timeIntervalSince1970: 1_000_000))

	init() {
		loader = URLSessionImageDataLoader(session: Self.makeSession(storingIn: folder))
	}

	@Test
	func `An image younger than the lifetime loads without a request, also after a launch`() async throws {
		let url = try makeImageURL()
		try await load(url, in: makeCache(lifetime: .seconds(100)))
		advance(by: 99)

		try await load(url, in: makeCache(lifetime: .seconds(100)))

		#expect(URLProtocolStub.cachePolicies(for: url).count == 1)
	}

	@Test
	func `An older image asks the server if it changed, and is young again after the answer`() async throws {
		let url = try makeTaggedImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, in: cache)
		advance(by: 100)

		try await load(url, in: cache)
		advance(by: 99)
		try await load(url, in: cache)

		#expect(URLProtocolStub.knownTags(for: url) == [nil, "v1"])
	}

	@Test
	func `Asks with the session that stores nothing, because the other one can replace the dated file`() async throws {
		let url = try makeImageURL()
		let session = Self.makeSession(storingIn: folder, protocolClass: FailingProtocol.self)
		let loader = URLSessionImageDataLoader(session: session, uncachedSession: Self.makeSession(storingIn: nil))

		try await load(url, with: loader, in: makeCache(lifetime: .seconds(100)))

		#expect(folder.contains(url))
	}

	@Test
	func `A shorter lifetime also counts for the images that are already on disk`() async throws {
		let url = try makeImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, in: cache)
		advance(by: 50)

		cache.diskLifetime = .seconds(10)
		try await load(url, in: cache)

		#expect(URLProtocolStub.cachePolicies(for: url).count == 2)
	}

	@Test
	func `An image from the future asks the server`() async throws {
		let url = try makeImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, in: cache)
		advance(by: -1000)

		try await load(url, in: cache)

		#expect(URLProtocolStub.cachePolicies(for: url).count == 2)
	}

	@Test
	func `Without a lifetime the session decides what it stores`() async throws {
		let url = try makeImageURL()
		let cache = makeCache(lifetime: nil)

		try await load(url, in: cache)
		try await load(url, in: cache)

		#expect(URLProtocolStub.cachePolicies(for: url) == [.useProtocolCachePolicy, .useProtocolCachePolicy])
		#expect(!folder.contains(url))
	}

	@Test
	func `A removed image loads again from the server`() async throws {
		let url = try makeTaggedImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, in: cache)

		cache.removeImage(for: url, loader: loader)
		try await load(url, in: cache)

		#expect(URLProtocolStub.knownTags(for: url) == [nil, nil])
	}

	@Test
	func `A cleared cache loads its images again from the server`() async throws {
		let url = try makeTaggedImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, in: cache)

		cache.removeAll()
		try await load(url, in: cache)

		#expect(URLProtocolStub.knownTags(for: url) == [nil, nil])
	}

	@Test(arguments: Removal.allCases, [false, true])
	func `A file that a load stored before its removal does not stay on disk`(removal: Removal, isRenewed: Bool) async throws {
		let url = try makeTaggedImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		if isRenewed {
			try await load(url, in: cache)
			advance(by: 100)
		}
		let end = ImageDataLoaderSpy()
		let slowLoader = LoaderWithLateEnd(loader: loader, end: end)
		let running = await startWaiting { _ = try await load(url, with: slowLoader, in: cache) }
		try #require(await end.wait(for: .started(url)))
		#expect(URLProtocolStub.knownTags(for: url).last == (isRenewed ? "v1" : .some(nil)))

		switch removal {
		case .image: cache.removeImage(for: url, loader: slowLoader)
		case .all: cache.removeAll()
		}
		end.complete(with: Data())
		try await running.value

		#expect(await folder.waitUntilRemoved(url))
	}

	@Test
	func `A redirect to another image shows the new one, also when it has the same tag`() async throws {
		let oldURL = try #require(URL(string: "https://example.com/old"))
		let newURL = try #require(URL(string: "https://example.com/new"))
		let old = try TestImage.data(width: 2, height: 2)
		let new = try TestImage.data(width: 4, height: 4)
		let (url, _) = try URLProtocolStub.makeURL(responding: .tagged("v1", data: old, finalURL: oldURL))
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, in: cache)

		URLProtocolStub.respond(to: url, with: .tagged("v1", data: new, finalURL: newURL))
		#expect(try await load(url, in: cache).width == 2)
		advance(by: 100)

		#expect(try await load(url, in: cache).width == 4)
		#expect(try await load(url, in: cache).width == 4)
		#expect(URLProtocolStub.knownTags(for: url) == [nil, "v1", nil])
	}

	@Test
	func `A removed image loads again once when its loader asks for another URL`() async throws {
		let wrappedURL = try makeTaggedImageURL()
		let wrapper = WrappingLoader(loader: loader, wrappedURL: wrappedURL)
		let url = try #require(URL(string: "https://example.com/any"))
		let cache = makeCache(lifetime: .seconds(100))
		try await load(url, with: wrapper, in: cache)

		cache.removeImage(for: url, loader: wrapper)
		try await load(url, with: wrapper, in: cache)
		try await load(url, with: wrapper, in: cache)

		#expect(URLProtocolStub.knownTags(for: wrappedURL) == [nil, nil])
	}

	@Test
	func `A new file that is too large removes the old one`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data(count: 1)))
		let lifetime = DiskLifetime(duration: .seconds(100), cache: folder.cache) { .now }

		try await DiskLifetime.$current.withValue(lifetime) {
			_ = try await loader.data(from: url)
			try #require(folder.contains(url))
			URLProtocolStub.respond(to: url, with: .http(status: 200, data: Data(count: 500_001)))
			_ = try await HTTPCaching.$current.withValue(.reload) { try await loader.data(from: url) }
		}

		#expect(await folder.waitUntilRemoved(url))
	}

	@Test
	func `Throws cancellation instead of the data on disk when the task is already cancelled`() async throws {
		let url = try makeImageURL()
		let lifetime = DiskLifetime(duration: .seconds(100), cache: folder.cache) { Date(timeIntervalSince1970: 0) }
		_ = try await DiskLifetime.$current.withValue(lifetime) { try await loader.data(from: url) }

		let load = await startWaiting {
			withUnsafeCurrentTask { $0?.cancel() }
			return try await DiskLifetime.$current.withValue(lifetime) { try await loader.data(from: url) }
		}

		await #expect(throws: CancellationError.self) { try await load.value }
	}

	@Test
	func `Data that is not an image does not stay on disk, also when a loader asks for another URL`() async throws {
		let finalURL = try #require(URL(string: "https://example.com/final"))
		let (wrappedURL, _) = try URLProtocolStub.makeURL(
			responding: .http(status: 200, data: Data("not-an-image".utf8), finalURL: finalURL),
		)
		let wrapper = WrappingLoader(loader: loader, wrappedURL: wrappedURL)
		let url = try #require(URL(string: "https://example.com/any"))

		await #expect(throws: ImageLoadingError.invalidImageData) {
			try await load(url, with: wrapper, in: makeCache(lifetime: .seconds(100)))
		}

		#expect(await folder.waitUntilRemoved(wrappedURL))
	}

	@Test
	func `An error page does not stay on disk`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 404, data: Data("not-found".utf8)))

		await #expect(throws: ImageLoadingError.unexpectedStatusCode(404)) {
			try await load(url, in: makeCache(lifetime: .seconds(100)))
		}

		#expect(!folder.contains(url))
	}

	@Test
	func `A loader with its own session ignores the lifetime`() async throws {
		let url = try makeImageURL()
		let ownFolder = DiskCacheFolder()
		let ownLoader = URLSessionImageDataLoader(session: Self.makeSession(storingIn: ownFolder))
		let cache = makeCache(lifetime: .seconds(100))

		try await load(url, with: ownLoader, in: cache)
		try await load(url, with: ownLoader, in: cache)

		#expect(URLProtocolStub.cachePolicies(for: url) == [.useProtocolCachePolicy, .useProtocolCachePolicy])
		#expect(!ownFolder.contains(url))
	}

	@Test
	func `With a disk limit of zero it stores nothing`() async throws {
		let url = try makeImageURL()
		let cache = makeCache(lifetime: .seconds(100))
		cache.diskLimit = 0

		try await load(url, in: cache)
		try await load(url, in: cache)

		#expect(URLProtocolStub.cachePolicies(for: url).count == 2)
	}

	@Test(arguments: [(500_000, true), (500_001, false)])
	func `Stores only files up to a twentieth of the limit`(byteCount: Int, isStored: Bool) async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data(count: byteCount)))
		let lifetime = DiskLifetime(duration: .seconds(100), cache: folder.cache) { .now }

		_ = try await DiskLifetime.$current.withValue(lifetime) { try await loader.data(from: url) }

		#expect(folder.contains(url) == isStored)
	}

	private func makeCache(lifetime: Duration?) -> ImageCache {
		let cache = ImageCache(diskCache: folder.cache, now: { [date] in date.withLock { $0 } }) { ForgetfulMemoryCache() }
		cache.diskLifetime = lifetime
		return cache
	}

	private func makeImageURL() throws -> URL {
		try URLProtocolStub.makeURL(responding: .http(status: 200, data: TestImage.data())).url
	}

	private func makeTaggedImageURL() throws -> URL {
		try URLProtocolStub.makeURL(responding: .tagged("v1", data: TestImage.data())).url
	}

	private static func makeSession(
		storingIn folder: DiskCacheFolder?,
		protocolClass: URLProtocol.Type = URLProtocolStub.self,
	) -> URLSession {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [protocolClass]
		configuration.urlCache = folder?.cache
		return URLSession(configuration: configuration)
	}

	private func advance(by seconds: TimeInterval) {
		date.withLock { $0 += seconds }
	}

	@discardableResult
	private func load(_ url: URL, with loader: (any ImageDataLoader)? = nil, in cache: ImageCache) async throws -> DecodedImage {
		let pipeline = ImagePipeline(loader: loader ?? self.loader, cache: cache)
		return try await pipeline.image(for: ImageRequest(url: url, targetSize: nil))
	}
}
