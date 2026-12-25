//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation

struct ImageRequest: Hashable {
	let url: URL
	/// Nil asks for the full size.
	let targetSize: PixelSize?

	/// The decoder makes an image that covers the target size or the largest one that it can.
	func isFullSize(_ image: DecodedImage) -> Bool {
		targetSize?.isCovered(by: image) != true
	}
}
