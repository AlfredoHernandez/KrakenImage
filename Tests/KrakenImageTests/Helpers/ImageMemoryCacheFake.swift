//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation

/// Never drops an image, unlike `NSCache`.
final class ImageMemoryCacheFake: ImageMemoryCache {
	private var images = [ImageKey: DecodedImage]()

	func image(for key: ImageKey) -> DecodedImage? {
		images[key]
	}

	func insert(_ image: DecodedImage, for key: ImageKey) {
		images[key] = image
	}

	func removeImage(for key: ImageKey) {
		images[key] = nil
	}
}

struct ForgetfulMemoryCache: ImageMemoryCache {
	func image(for _: ImageKey) -> DecodedImage? {
		nil
	}

	func insert(_: DecodedImage, for _: ImageKey) {}

	func removeImage(for _: ImageKey) {}
}

extension ImageCache {
	convenience init(diskCache: URLCache? = nil) {
		self.init(diskCache: diskCache) { ImageMemoryCacheFake() }
	}
}
