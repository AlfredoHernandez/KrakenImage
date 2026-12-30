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

	private func load(_ url: URL, with loader: (any ImageDataLoader)? = nil, in cache: ImageCache) async throws {
		let pipeline = ImagePipeline(loader: loader ?? self.loader, cache: cache)
		_ = try await pipeline.image(for: ImageRequest(url: url, targetSize: nil))
	}
}
