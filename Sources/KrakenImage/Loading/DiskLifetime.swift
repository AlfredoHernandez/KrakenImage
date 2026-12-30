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

		/// With them, a server that has the same file answers 304 and sends no data.
		var conditionalHeaders: [String: String] {
			var headers = [String: String]()
			headers["If-None-Match"] = response.value(forHTTPHeaderField: "ETag")
			headers["If-Modified-Since"] = response.value(forHTTPHeaderField: "Last-Modified")
			return headers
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
		// `URLSession` has the same limit, but `URLCache` does not check it.
		guard data.count <= cache.diskCapacity / 20, let response = response as? HTTPURLResponse else { return }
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

	/// For a file that the server says did not change.
	func renew(_ file: File, for url: URL) {
		store(file.data, from: file.response, for: url)
	}

	private func isYoung(_ response: HTTPURLResponse) -> Bool {
		guard let header = response.value(forHTTPHeaderField: Self.dateHeader), let storedAt = TimeInterval(header) else { return false }
		let age = now().timeIntervalSince1970 - storedAt
		return age >= 0 && .seconds(age) < duration
	}
}
