//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import os
import Testing

final class URLProtocolStub: URLProtocol {
	enum Response: Sendable {
		/// With a final URL, the response is the one after a redirect.
		case http(status: Int, data: Data, finalURL: URL? = nil)
		case failure(any Error)
		case pending
	}

	enum Event: Sendable {
		case started
		case stopped
	}

	private struct Registration: Sendable {
		let response: Response
		let events: AsyncStream<Event>.Continuation
		var cachePolicies = [URLRequest.CachePolicy]()

		var hasStarted: Bool {
			!cachePolicies.isEmpty
		}
	}

	private static let registrations = OSAllocatedUnfairLock(initialState: [URL: Registration]())

	static func makeURL(responding response: Response) throws -> (url: URL, events: AsyncStream<Event>) {
		let url = try #require(URL(string: "https://\(UUID().uuidString.lowercased()).invalid/image"))
		let (events, continuation) = AsyncStream.makeStream(of: Event.self)
		registrations.withLock { $0[url] = Registration(response: response, events: continuation) }
		return (url, events)
	}

	/// The policy of each request that started, in order.
	static func cachePolicies(for url: URL) -> [URLRequest.CachePolicy] {
		registrations.withLock { $0[url]?.cachePolicies ?? [] }
	}

	/// Lets a waiting test fail at once when the load ends without a request. After a start it does
	/// nothing, because `stopLoading` can arrive later than the end of the load.
	static func finishEventsUnlessStarted(for url: URL) {
		registrations.withLock { registrations in
			guard let registration = registrations[url], !registration.hasStarted else { return }
			registration.events.finish()
		}
	}

	override class func canInit(with request: URLRequest) -> Bool {
		["http", "https"].contains(request.url?.scheme)
	}

	override class func canonicalRequest(for request: URLRequest) -> URLRequest {
		request
	}

	override func startLoading() {
		guard let url = request.url, let response = Self.start(url, cachePolicy: request.cachePolicy) else {
			client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
			return
		}

		switch response {
		case let .http(status, data, finalURL):
			send(status: status, data: data, from: finalURL ?? url)
		case let .failure(error):
			client?.urlProtocol(self, didFailWithError: error)
		case .pending:
			break
		}
	}

	override func stopLoading() {
		guard let url = request.url else { return }
		Self.registrations.withLock { _ = $0[url]?.events.yield(.stopped) }
	}

	private static func start(_ url: URL, cachePolicy: URLRequest.CachePolicy) -> Response? {
		registrations.withLock { registrations in
			registrations[url]?.cachePolicies.append(cachePolicy)
			registrations[url]?.events.yield(.started)
			return registrations[url]?.response
		}
	}

	private func send(status: Int, data: Data, from url: URL) {
		guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) else {
			client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
			return
		}
		client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
		client?.urlProtocol(self, didLoad: data)
		client?.urlProtocolDidFinishLoading(self)
	}
}
