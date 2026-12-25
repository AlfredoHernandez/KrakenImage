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
	/// Throws `CancellationError` when the calling task is cancelled.
	func data(from url: URL) async throws -> Data
}

public extension ImageDataLoader where Self: AnyObject {
	static func == (lhs: Self, rhs: Self) -> Bool {
		lhs === rhs
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(ObjectIdentifier(self))
	}
}
