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

	func isCovered(by image: DecodedImage) -> Bool {
		image.width >= width && image.height >= height
	}
}

extension PixelSize {
	/// The next of a few fixed sizes, so that a view that changes its size a little does not need a new image.
	var roundedUpToStep: PixelSize {
		PixelSize(width: Self.step(from: width), height: Self.step(from: height))
	}

	/// The steps are 64, 96, 128, 192, 256, 384 and so on.
	private static func step(from side: Int) -> Int {
		var step = 64
		while step < side, step < 1 << 20 {
			step += step / 2
			if step < side {
				step = step / 3 * 4
			}
		}
		return step
	}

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
