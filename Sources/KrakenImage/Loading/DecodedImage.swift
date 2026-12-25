//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics

/// A class, so that `NSCache` can store it.
final class DecodedImage: Sendable {
	let cgImage: CGImage
	/// 1 at the full size and less when the decoder made the image smaller.
	let scale: CGFloat
	/// The decoder cannot make a larger one from the same data. Its scale can still be less than 1, because of the limit.
	let isLargest: Bool
	let animation: ImageAnimation?

	init(_ cgImage: CGImage, scale: CGFloat = 1, isLargest: Bool = true, animation: ImageAnimation? = nil) {
		self.cgImage = cgImage
		self.scale = scale
		self.isLargest = isLargest
		self.animation = animation
	}

	var width: Int {
		cgImage.width
	}

	var height: Int {
		cgImage.height
	}

	var byteCount: Int {
		cgImage.bytesPerRow * height + (animation?.data.count ?? 0)
	}
}
