//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

extension URLSession {
	static let images = makeImageSession(cache: .images)
	static let uncachedImages = makeImageSession(cache: nil)

	private static func makeImageSession(cache: URLCache?) -> URLSession {
		let configuration = URLSessionConfiguration.default
		configuration.urlCache = cache
		return URLSession(configuration: configuration)
	}
}

extension URLCache {
	/// It has no memory, because `ImageCache` keeps the decoded images there. `URLCache` stores no response larger than
	/// 5% of its capacity, so the limit here is 10 MB for each image.
	static let images = URLCache(memoryCapacity: 0, diskCapacity: 200_000_000, directory: imagesDirectory)

	/// Apps without a sandbox share the caches directory of the user.
	private static var imagesDirectory: URL {
		let app = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName
		return URL.cachesDirectory.appending(components: app, "KrakenImage", directoryHint: .isDirectory)
	}
}
