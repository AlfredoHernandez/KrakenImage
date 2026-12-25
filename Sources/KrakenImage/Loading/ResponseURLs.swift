//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import os

/// The URLs after redirects of the responses that a download got, because `URLCache` stores them under those URLs. A
/// task-local value, for the same reason as `HTTPCaching`.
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
