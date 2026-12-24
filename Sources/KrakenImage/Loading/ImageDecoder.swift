//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import ImageIO

enum ImageDecoder {
	/// The image is upright and already decoded, so drawing it does no decoding on the main thread.
	///
	/// Throws `ImageLoadingError.invalidImageData`, or `CancellationError` when the calling task is cancelled.
	@concurrent
	static func decode(_ data: Data) async throws -> CGImage {
		try Task.checkCancellation()
		// A thumbnail with no maximum size keeps every pixel, and ImageIO applies the orientation only to thumbnails.
		let options = [
			kCGImageSourceCreateThumbnailFromImageAlways: true,
			kCGImageSourceCreateThumbnailWithTransform: true,
			kCGImageSourceShouldCacheImmediately: true,
		] as CFDictionary
		guard
			let source = CGImageSourceCreateWithData(data as CFData, nil),
			let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options)
		else {
			throw ImageLoadingError.invalidImageData
		}
		return image
	}
}
