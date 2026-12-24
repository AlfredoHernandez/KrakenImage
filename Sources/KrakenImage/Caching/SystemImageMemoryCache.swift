//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation

/// `NSCache` also empties itself when the system needs memory.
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

	private let cache = NSCache<KeyObject, CGImage>()

	/// The limit is in bytes.
	init(limit: Int) {
		cache.totalCostLimit = limit
	}

	func image(for key: ImageKey) -> CGImage? {
		cache.object(forKey: KeyObject(key))
	}

	func insert(_ image: CGImage, for key: ImageKey) {
		cache.setObject(image, forKey: KeyObject(key), cost: image.bytesPerRow * image.height)
	}
}
