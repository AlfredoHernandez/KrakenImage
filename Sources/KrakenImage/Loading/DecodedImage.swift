//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics

/// A class, so that `NSCache` can store it.
final class DecodedImage: Sendable {
	let cgImage: CGImage
	/// 1 at the full size and less when the decoder made the image smaller.
	let scale: CGFloat

	init(_ cgImage: CGImage, scale: CGFloat = 1) {
		self.cgImage = cgImage
		self.scale = scale
	}

	var width: Int {
		cgImage.width
	}

	var height: Int {
		cgImage.height
	}
}
