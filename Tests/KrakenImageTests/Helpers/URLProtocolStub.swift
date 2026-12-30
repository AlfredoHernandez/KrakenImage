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
		/// Answers 304 without data to a request that already has this `ETag`.
		case tagged(String, data: Data, finalURL: URL? = nil)
		/// Sends the data and never ends. `URLSession` delivers nothing until it has more than 512 bytes.
		case endless(data: Data, declaredLength: Int? = nil)
		case failure(any Error)
		case pending
	}

	enum Event: Sendable {
		case started
		case stopped
	}

	private struct Registration: Sendable {
		var response: Response
		let events: AsyncStream<Event>.Continuation
		var requests = [URLRequest]()

		var hasStarted: Bool {
			!requests.isEmpty
		}
	}

	private static let registrations = OSAllocatedUnfairLock(initialState: [URL: Registration]())

	static func makeURL(responding response: Response) throws -> (url: URL, events: AsyncStream<Event>) {
		let url = try #require(URL(string: "https://\(UUID().uuidString.lowercased()).invalid/image"))
		let (events, continuation) = AsyncStream.makeStream(of: Event.self)
		registrations.withLock { $0[url] = Registration(response: response, events: continuation) }
		return (url, events)
	}

	static func requests(for url: URL) -> [URLRequest] {
		registrations.withLock { $0[url]?.requests ?? [] }
	}

	static func cachePolicies(for url: URL) -> [URLRequest.CachePolicy] {
		requests(for: url).map(\.cachePolicy)
	}

	static func respond(to url: URL, with response: Response) {
		registrations.withLock { $0[url]?.response = response }
	}

	static func knownTags(for url: URL) -> [String?] {
		requests(for: url).map { $0.value(forHTTPHeaderField: "If-None-Match") }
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
		guard let url = request.url, let response = Self.start(url, with: request) else {
			client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
			return
		}

		switch response {
		case let .http(status, data, finalURL):
			send(status: status, data: data, from: finalURL ?? url)

		case let .tagged(tag, data, finalURL):
			let isKnown = request.value(forHTTPHeaderField: "If-None-Match") == tag
			send(status: isKnown ? 304 : 200, data: isKnown ? Data() : data, headers: ["ETag": tag], from: finalURL ?? url)

		case let .endless(data, declaredLength):
			let headers = declaredLength.map { ["Content-Length": String($0)] }
			send(status: 200, data: data, headers: headers, from: url, isComplete: false)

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

	private static func start(_ url: URL, with request: URLRequest) -> Response? {
		registrations.withLock { registrations in
			registrations[url]?.requests.append(request)
			registrations[url]?.events.yield(.started)
			return registrations[url]?.response
		}
	}

	private func send(status: Int, data: Data, headers: [String: String]? = nil, from url: URL, isComplete: Bool = true) {
		guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers) else {
			client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
			return
		}
		client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
		client?.urlProtocol(self, didLoad: data)
		if isComplete {
			client?.urlProtocolDidFinishLoading(self)
		}
	}
}
