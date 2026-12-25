//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation

@MainActor
final class ImageStore {
	private let images: any ImageMemoryCache
	private let storedResponses: StoredResponses
	private let generation: Int
	private let downloads = SharedTasks<ImageKey, StoredResponses.Download>()
	private let loads = SharedTasks<ImageKey, CGImage>()

	init(images: any ImageMemoryCache, storedResponses: StoredResponses) {
		self.images = images
		self.storedResponses = storedResponses
		generation = storedResponses.generation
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
		let download = try await downloads.value(for: key.fullSize) { [self] in
			try await storedResponses.download(key.request.url, with: key.loader, generation: generation)
		}
		do {
			let image = try await ImageDecoder.decode(download.data, covering: key.request.targetSize)
			storedResponses.accept(download)
			return image
		} catch where !(error is CancellationError) {
			storedResponses.reject(download)
			throw error
		}
	}
}
