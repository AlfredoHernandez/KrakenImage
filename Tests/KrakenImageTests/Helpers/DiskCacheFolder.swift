//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import Testing

/// A temporary folder with a real `URLCache`.
final class DiskCacheFolder: Sendable {
	let cache: URLCache
	private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

	init() {
		cache = Self.open(folder)
	}

	deinit {
		try? FileManager.default.removeItem(at: folder)
	}

	/// Stores again until the response is on disk, because `URLCache` can lose one that arrives right after a removal.
	func store(_ url: URL) async throws {
		let headers = ["Cache-Control": "max-age=3600"]
		let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers))
		while !hasOnDisk(url) {
			try Task.checkCancellation()
			cache.storeCachedResponse(CachedURLResponse(response: response, data: Data("stored".utf8)), for: URLRequest(url: url))
			await Task.yield()
		}
	}

	/// Returns false when the test's time limit cancels it.
	func waitUntilRemoved(_ url: URL) async -> Bool {
		while hasOnDisk(url) {
			if Task.isCancelled {
				return false
			}
			await Task.yield()
		}
		return true
	}

	/// Opens the folder again, like the next launch of an app.
	func hasOnDisk(_ url: URL) -> Bool {
		Self.open(folder).cachedResponse(for: URLRequest(url: url)) != nil
	}

	private static func open(_ folder: URL) -> URLCache {
		URLCache(memoryCapacity: 0, diskCapacity: 10_000_000, directory: folder)
	}
}
