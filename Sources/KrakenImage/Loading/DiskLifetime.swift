//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

/// Decides with its own date, and not with the HTTP headers, when a stored response is too old. A task-local value, for
/// the same reason as `HTTPCaching`.
struct DiskLifetime {
	struct File {
		let data: Data
		let isYoung: Bool
		fileprivate let response: HTTPURLResponse

		/// The last one after the redirects.
		var responseURL: URL? {
			response.url
		}

		/// A server that still has this file answers 304 and sends no data.
		func conditional(_ request: URLRequest) -> URLRequest {
			var request = request
			request.setValue(response.value(forHTTPHeaderField: "ETag"), forHTTPHeaderField: "If-None-Match")
			request.setValue(response.value(forHTTPHeaderField: "Last-Modified"), forHTTPHeaderField: "If-Modified-Since")
			return request
		}
	}

	@TaskLocal static var current: DiskLifetime?

	private static let dateHeader = "KrakenImage-Stored-At"

	let duration: Duration
	let cache: URLCache
	let now: @Sendable () -> Date

	func file(for url: URL) -> File? {
		guard
			let stored = cache.cachedResponse(for: URLRequest(url: url)),
			let response = stored.response as? HTTPURLResponse
		else {
			return nil
		}
		return File(data: stored.data, isYoung: isYoung(response), response: response)
	}

	/// Under the URL of the request, also after a redirect.
	func store(_ data: Data, from response: URLResponse, for url: URL) {
		guard let response = response as? HTTPURLResponse else { return }
		// `URLSession` has the same limit, but `URLCache` does not check it.
		guard data.count <= cache.diskCapacity / 20 else {
			cache.removeCachedResponse(for: URLRequest(url: url))
			return
		}
		var headers = response.allHeaderFields as? [String: String] ?? [:]
		headers[Self.dateHeader] = String(now().timeIntervalSince1970)
		let datedResponse = HTTPURLResponse(
			url: response.url ?? url,
			statusCode: response.statusCode,
			httpVersion: nil,
			headerFields: headers,
		)
		guard let datedResponse else { return }
		cache.storeCachedResponse(CachedURLResponse(response: datedResponse, data: data), for: URLRequest(url: url))
	}

	func renew(_ file: File, for url: URL) {
		store(file.data, from: file.response, for: url)
	}

	private func isYoung(_ response: HTTPURLResponse) -> Bool {
		guard let header = response.value(forHTTPHeaderField: Self.dateHeader), let storedAt = TimeInterval(header) else { return false }
		let age = now().timeIntervalSince1970 - storedAt
		return age >= 0 && .seconds(age) < duration
	}
}
