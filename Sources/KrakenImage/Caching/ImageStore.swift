//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

@MainActor
final class ImageStore {
	private final class RunningLoad {
		let key: ImageKey
		var isRemoved = false

		init(key: ImageKey) {
			self.key = key
		}
	}

	private let images: any ImageMemoryCache
	private let storedResponses: StoredResponses
	let downloads = SharedTasks<ImageKey, StoredResponses.Download>()
	private let loads = SharedTasks<ImageKey, DecodedImage>()
	private var runningLoads = [RunningLoad]()

	init(images: any ImageMemoryCache, storedResponses: StoredResponses) {
		self.images = images
		self.storedResponses = storedResponses
	}

	var memoryLimit: Int {
		get { images.limit }
		set { images.limit = newValue }
	}

	func image(for key: ImageKey) -> DecodedImage? {
		imageOfAnySize(for: key).flatMap { key.request.isSatisfied(by: $0) ? $0 : nil }
	}

	/// The memory has only the largest image that loaded for each cache key, because it also serves the smaller sizes.
	func imageOfAnySize(for key: ImageKey) -> DecodedImage? {
		images.image(for: key.inMemory)
	}

	func loadImage(for key: ImageKey) async throws -> DecodedImage {
		if let image = image(for: key) {
			return image
		}
		return try await loads.value(for: key) { [self] in
			let load = RunningLoad(key: key.inMemory)
			runningLoads.append(load)
			defer { runningLoads.removeAll { $0 === load } }
			let image = try await downloadImage(for: key)
			if !load.isRemoved {
				insert(image, for: key)
			}
			return image
		}
	}

	func removeImage(for key: ImageKey) {
		let keyInMemory = key.inMemory
		for load in runningLoads where load.key == keyInMemory {
			load.isRemoved = true
		}
		images.removeImage(for: keyInMemory)
		loads.stopSharing { $0.inMemory == keyInMemory }
		downloads.stopSharing { $0.inMemory == keyInMemory }
		storedResponses.removeResponse(for: key.fullSize)
	}

	private func insert(_ image: DecodedImage, for key: ImageKey) {
		// Another load can have finished first with an image that also serves this request.
		guard self.image(for: key) == nil else { return }
		images.insert(image, for: key.inMemory)
	}

	private func downloadImage(for key: ImageKey) async throws -> DecodedImage {
		let download = try await downloads.value(for: key.fullSize) { [self] in
			try await storedResponses.download(key.fullSize)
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
