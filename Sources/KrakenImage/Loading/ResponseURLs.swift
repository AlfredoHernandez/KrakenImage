//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import os

/// The URLs under which `URLCache` can have the responses of a download: the ones after redirects and, with a
/// `DiskLifetime`, the one of the request. A task-local value, for the same reason as `HTTPCaching`.
final class ResponseURLs: Sendable {
	@TaskLocal static var current: ResponseURLs?

	private let urls = OSAllocatedUnfairLock(initialState: Set<URL>())

	var all: Set<URL> {
		urls.withLock { $0 }
	}

	func insert(_ url: URL) {
		urls.withLock { _ = $0.insert(url) }
	}
}
