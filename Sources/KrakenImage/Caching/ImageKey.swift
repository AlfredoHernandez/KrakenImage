//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

struct ImageKey: Hashable {
	let loader: any ImageDataLoader
	let request: ImageRequest

	var fullSize: ImageKey {
		ImageKey(loader: loader, request: ImageRequest(url: request.url, targetSize: nil))
	}

	/// Only the memory uses the key of the loader. A download keeps its own URL, because the signature of another one can
	/// have expired.
	var inMemory: ImageKey {
		ImageKey(loader: loader, request: ImageRequest(url: loader.cacheKey(for: request.url), targetSize: nil))
	}

	static func == (lhs: ImageKey, rhs: ImageKey) -> Bool {
		lhs.request == rhs.request && AnyHashable(lhs.loader) == AnyHashable(rhs.loader)
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(request)
		hasher.combine(AnyHashable(loader))
	}
}
