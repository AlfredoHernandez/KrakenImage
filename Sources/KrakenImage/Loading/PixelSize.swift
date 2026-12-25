//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics

struct PixelSize: Hashable {
	let width: Int
	let height: Int

	/// Not an `Int`, because the sides that a damaged image says it has can overflow it.
	var pixelCount: Double {
		Double(width) * Double(height)
	}

	func isCovered(by image: CGImage) -> Bool {
		image.width >= width && image.height >= height
	}
}

extension PixelSize {
	/// Nil when a side is not a positive number of pixels that fits in an `Int`.
	init?(points: CGSize, scale: CGFloat) {
		guard
			let width = Int(exactly: (points.width * scale).rounded(.up)),
			let height = Int(exactly: (points.height * scale).rounded(.up)),
			width > 0, height > 0, scale > 0
		else {
			return nil
		}
		self.init(width: width, height: height)
	}
}
