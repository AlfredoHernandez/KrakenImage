//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

/// Equal loaders share their cached images and their running downloads, so a loader is equal to another only if both
/// give the same data for a URL. A class or an actor is equal only to itself: keep one instance, because a new one in
/// each `body` finds nothing in the cache and restarts the loads each time. If yours has its own `==`, write
/// `hash(into:)` too.
///
/// If the compiler says that its conformance to `Hashable` is isolated to the main actor, declare it `nonisolated`.
public protocol ImageDataLoader: Hashable, Sendable {
	/// Throws `CancellationError` when the calling task is cancelled. For a failure of the connection, throw the `URLError`
	/// of the system, so that the image loads again when the connection returns.
	func data(from url: URL) async throws -> Data

	/// URLs with the same key share one image in memory, so an image with a new signature in its URL shows at once. By
	/// default the key is the URL. Never remove a part that changes the image, such as its size.
	///
	/// The HTTP cache on disk does not use the key. Views call this often, so keep it fast.
	func cacheKey(for url: URL) -> URL
}

public extension ImageDataLoader {
	func cacheKey(for url: URL) -> URL {
		url
	}
}

public extension ImageDataLoader where Self: AnyObject {
	static func == (lhs: Self, rhs: Self) -> Bool {
		lhs === rhs
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(ObjectIdentifier(self))
	}
}
