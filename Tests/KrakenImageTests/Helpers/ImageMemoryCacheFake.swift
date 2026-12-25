//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation

/// Never drops an image, unlike `NSCache`.
final class ImageMemoryCacheFake: ImageMemoryCache {
	private var images = [ImageKey: CGImage]()

	func image(for key: ImageKey) -> CGImage? {
		images[key]
	}

	func insert(_ image: CGImage, for key: ImageKey) {
		images[key] = image
	}
}

struct ForgetfulMemoryCache: ImageMemoryCache {
	func image(for _: ImageKey) -> CGImage? {
		nil
	}

	func insert(_: CGImage, for _: ImageKey) {}
}

extension ImageCache {
	convenience init(diskCache: URLCache? = nil) {
		self.init(diskCache: diskCache) { ImageMemoryCacheFake() }
	}
}
