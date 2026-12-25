//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@MainActor
struct ImagePipeline {
	let loader: any ImageDataLoader
	/// Without a cache, each load downloads and decodes on its own, and nothing is kept.
	let cache: ImageCache?

	func key(for request: ImageRequest) -> ImageKey {
		ImageKey(loader: loader, request: request)
	}

	func cachedImage(for request: ImageRequest) -> DecodedImage? {
		cache?.store.image(for: key(for: request))
	}

	/// It can have fewer pixels than the request needs.
	func cachedImageOfAnySize(for request: ImageRequest) -> DecodedImage? {
		cache?.store.imageOfAnySize(for: key(for: request))
	}

	/// Throws `CancellationError` when the calling task is cancelled.
	func image(for request: ImageRequest) async throws -> DecodedImage {
		if let cache {
			return try await cache.store.loadImage(for: key(for: request))
		}
		let data = try await HTTPCaching.$current.withValue(.off) { try await loader.data(from: request.url) }
		return try await ImageDecoder.decode(data, covering: request.targetSize)
	}
}
