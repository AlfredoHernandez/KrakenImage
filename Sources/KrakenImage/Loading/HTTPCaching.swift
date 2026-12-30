//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

/// A task-local value, so it also reaches a `URLSessionImageDataLoader` that an app wraps in a loader of its own.
enum HTTPCaching {
	/// Follows the HTTP cache headers, or the `DiskLifetime` if there is one.
	case standard
	/// Ignores the stored response and replaces it.
	case reload
	/// Ignores the stored response and, in the default session, stores nothing.
	case off

	@TaskLocal static var current = HTTPCaching.standard
}
