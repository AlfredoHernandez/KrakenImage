//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

@MainActor
final class ImageStore {
	private let images: any ImageMemoryCache
	private let storedResponses: StoredResponses
	let downloads = SharedTasks<ImageKey, StoredResponses.Download>()
	private let loads = SharedTasks<ImageKey, DecodedImage>()
	/// How many times each image was removed, so that a load from before a removal does not keep its image.
	private var removals = [ImageKey: Int]()

	init(images: any ImageMemoryCache, storedResponses: StoredResponses) {
		self.images = images
		self.storedResponses = storedResponses
	}

	func image(for key: ImageKey) -> DecodedImage? {
		imageOfAnySize(for: key).flatMap { key.request.isSatisfied(by: $0) ? $0 : nil }
	}

	/// The memory has only the largest image that loaded for each URL, because it also serves the smaller sizes.
	func imageOfAnySize(for key: ImageKey) -> DecodedImage? {
		images.image(for: key.fullSize)
	}

	func loadImage(for key: ImageKey) async throws -> DecodedImage {
		if let image = image(for: key) {
			return image
		}
		let removal = removals[key.fullSize]
		return try await loads.value(for: key) { [self] in
			let image = try await downloadImage(for: key)
			if removals[key.fullSize] == removal {
				insert(image, for: key)
			}
			return image
		}
	}

	func removeImage(for key: ImageKey) {
		let key = key.fullSize
		removals[key, default: 0] += 1
		images.removeImage(for: key)
		loads.stopSharing { $0.fullSize == key }
		downloads.stopSharing { $0 == key }
		storedResponses.removeResponse(for: key.request.url)
	}

	private func insert(_ image: DecodedImage, for key: ImageKey) {
		// Another load can have finished first with an image that also serves this request.
		guard self.image(for: key) == nil else { return }
		images.insert(image, for: key.fullSize)
	}

	private func downloadImage(for key: ImageKey) async throws -> DecodedImage {
		let download = try await downloads.value(for: key.fullSize) { [self] in
			try await storedResponses.download(key.request.url, with: key.loader)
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
