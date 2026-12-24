//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation

struct ImageRequest: Hashable {
	let url: URL
	/// Nil asks for the full size.
	let targetSize: PixelSize?

	/// The decoder makes an image that covers the target size or keeps every pixel.
	func isFullSize(_ image: CGImage) -> Bool {
		targetSize?.isCovered(by: image) != true
	}
}
