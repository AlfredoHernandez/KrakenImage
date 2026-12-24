//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation

@MainActor
final class ImageStore {
	private let images: ImageMemoryCache
	private var storedResponses: StoredResponses
	private let downloads = SharedTasks<ImageKey, Data>()
	private let loads = SharedTasks<ImageKey, CGImage>()

	init(memoryLimit: Int, usesStoredResponses: Bool) {
		images = ImageMemoryCache(limit: memoryLimit)
		storedResponses = StoredResponses(areUsedByDefault: usesStoredResponses)
	}

	func image(for key: ImageKey) -> CGImage? {
		images.image(for: key) ?? images.image(for: key.fullSize)
	}

	func loadImage(for key: ImageKey) async throws -> CGImage {
		if let image = image(for: key) {
			return image
		}
		return try await loads.value(for: key) { [self] in
			let image = try await downloadImage(for: key)
			images.insert(image, for: key.request.isFullSize(image) ? key.fullSize : key)
			return image
		}
	}

	private func downloadImage(for key: ImageKey) async throws -> CGImage {
		let url = key.request.url
		do {
			let data = try await downloads.value(for: key.fullSize) { [self] in
				try await HTTPCaching.$current.withValue(storedResponses.caching(for: url)) {
					try await key.loader.data(from: url)
				}
			}
			let image = try await ImageDecoder.decode(data, covering: key.request.targetSize)
			storedResponses.setUsed(true, for: url)
			return image
		} catch where !(error is CancellationError) {
			storedResponses.setUsed(false, for: url)
			throw error
		}
	}
}
