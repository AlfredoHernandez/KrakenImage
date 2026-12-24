//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation

/// Keeps every image. `NSCache` does not when the Mac that runs the tests needs memory.
final class ImageMemoryCacheFake: ImageMemoryCache {
	private var images = [ImageKey: CGImage]()

	func image(for key: ImageKey) -> CGImage? {
		images[key]
	}

	func insert(_ image: CGImage, for key: ImageKey) {
		images[key] = image
	}
}

extension ImageCache {
	convenience init(diskCache: URLCache? = nil) {
		self.init(diskCache: diskCache) { ImageMemoryCacheFake() }
	}
}
