//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

final class SystemImageMemoryCache: ImageMemoryCache {
	private final class KeyObject: NSObject {
		private let key: ImageKey

		init(_ key: ImageKey) {
			self.key = key
		}

		override var hash: Int {
			key.hashValue
		}

		override func isEqual(_ object: Any?) -> Bool {
			(object as? KeyObject)?.key == key
		}
	}

	private let cache = NSCache<KeyObject, DecodedImage>()

	var limit: Int {
		didSet { applyLimit() }
	}

	init(limit: Int) {
		self.limit = limit
		applyLimit()
	}

	func image(for key: ImageKey) -> DecodedImage? {
		cache.object(forKey: KeyObject(key))
	}

	func insert(_ image: DecodedImage, for key: ImageKey) {
		cache.setObject(image, forKey: KeyObject(key), cost: image.cgImage.bytesPerRow * image.height)
	}

	func removeImage(for key: ImageKey) {
		cache.removeObject(forKey: KeyObject(key))
	}

	/// For `NSCache`, zero means no limit. Every image takes more than one byte.
	private func applyLimit() {
		cache.totalCostLimit = max(1, limit)
	}
}
