//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Testing

struct HTTPCachingTests {
	@Test
	func `Delivers a stored response that is still fresh without a request`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .pending)
		let sut = try URLSessionImageDataLoader(session: makeSession(storing: "stored", for: url))

		#expect(try await sut.data(from: url) == Data("stored".utf8))
	}

	@Test(arguments: [
		(HTTPCaching.standard, URLRequest.CachePolicy.useProtocolCachePolicy),
		(.reload, .reloadIgnoringLocalCacheData),
		(.off, .reloadIgnoringLocalCacheData),
	])
	func `Ignores the stored response except in standard caching`(caching: HTTPCaching, expected: URLRequest.CachePolicy) async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data("new".utf8)))
		let sut = URLSessionImageDataLoader(session: makeStubbedSession())

		_ = try await HTTPCaching.$current.withValue(caching) { try await sut.data(from: url) }

		#expect(URLProtocolStub.cachePolicies(for: url) == [expected])
	}

	@Test(arguments: [(HTTPCaching.standard, "stored"), (.off, "new")])
	func `Uses the session without a cache when caching is off`(caching: HTTPCaching, expected: String) async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data("new".utf8)))
		let sut = try URLSessionImageDataLoader(session: makeSession(storing: "stored", for: url), uncachedSession: makeStubbedSession())

		let data = try await HTTPCaching.$current.withValue(caching) { try await sut.data(from: url) }

		#expect(data == Data(expected.utf8))
	}

	@Test
	@MainActor
	func `The default loader stores responses only where the shared cache clears them`() throws {
		let sut = URLSessionImageDataLoader()

		let clearedCache = try #require(ImageCache.shared.storedResponses.cache)
		#expect(sut.session.configuration.urlCache === clearedCache)
		#expect(sut.uncachedSession.configuration.urlCache == nil)
	}

	/// It has no stub, because `URLSession` does not read its cache for the requests of a custom `URLProtocol`.
	private func makeSession(storing body: String, for url: URL) throws -> URLSession {
		let headers = ["Cache-Control": "max-age=3600"]
		let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers))
		let cache = URLCache(memoryCapacity: 1_000_000, diskCapacity: 0)
		cache.storeCachedResponse(CachedURLResponse(response: response, data: Data(body.utf8)), for: URLRequest(url: url))
		let configuration = URLSessionConfiguration.ephemeral
		configuration.urlCache = cache
		return URLSession(configuration: configuration)
	}

	private func makeStubbedSession() -> URLSession {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [URLProtocolStub.self]
		return URLSession(configuration: configuration)
	}
}
