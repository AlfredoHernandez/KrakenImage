//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import ImageIO

enum ImageDecoder {
	/// The image is upright and already decoded, so drawing it does no decoding on the main thread. It keeps its
	/// aspect ratio and covers both sides of the target, or has its full size when it is smaller or there is no target.
	///
	/// Throws `ImageLoadingError.invalidImageData`, or `CancellationError` when the calling task is cancelled.
	@concurrent
	static func decode(_ data: Data, covering target: PixelSize? = nil) async throws -> CGImage {
		try Task.checkCancellation()
		guard
			let source = CGImageSourceCreateWithData(data as CFData, nil),
			let image = image(from: source, covering: target)
		else {
			throw ImageLoadingError.invalidImageData
		}
		return image
	}

	private static func image(from source: CGImageSource, covering target: PixelSize?) -> CGImage? {
		// Without a maximum size, ImageIO limits the longest side to 10,000 pixels in most formats.
		guard let size = uprightSize(of: source) else { return image(from: source, longestSide: nil) }
		let fullSide = max(size.width, size.height)
		guard let target else { return image(from: source, longestSide: fullSide) }

		var side = scale(fullSide, of: size, toCover: target, limit: fullSide)
		// The image can be too short, because ImageIO rounds down and also changes the shape when the pixels are not
		// square. Then the next side is always longer, so the loop ends.
		while side < fullSide, let image = image(from: source, longestSide: side) {
			if target.isCovered(by: image) {
				return image
			}
			side = scale(side, of: PixelSize(width: image.width, height: image.height), toCover: target, limit: fullSide)
		}
		return image(from: source, longestSide: fullSide)
	}

	private static func scale(_ side: Int, of size: PixelSize, toCover target: PixelSize, limit: Int) -> Int {
		let coveringWidth = Double(side) * Double(target.width) / Double(size.width)
		let coveringHeight = Double(side) * Double(target.height) / Double(size.height)
		return Int(min(max(coveringWidth, coveringHeight).rounded(.up), Double(limit)))
	}

	private static func uprightSize(of source: CGImageSource) -> PixelSize? {
		guard
			let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
			let width = properties[kCGImagePropertyPixelWidth] as? Int,
			let height = properties[kCGImagePropertyPixelHeight] as? Int,
			width > 0, height > 0
		else {
			return nil
		}
		let orientation = (properties[kCGImagePropertyOrientation] as? UInt32).flatMap(CGImagePropertyOrientation.init)
		return switch orientation {
		case .leftMirrored, .right, .rightMirrored, .left: PixelSize(width: height, height: width)
		default: PixelSize(width: width, height: height)
		}
	}

	private static func image(from source: CGImageSource, longestSide: Int?) -> CGImage? {
		// ImageIO applies the orientation only to thumbnails.
		var options: [CFString: Any] = [
			kCGImageSourceCreateThumbnailFromImageAlways: true,
			kCGImageSourceCreateThumbnailWithTransform: true,
			kCGImageSourceShouldCacheImmediately: true,
		]
		options[kCGImageSourceThumbnailMaxPixelSize] = longestSide
		return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
	}
}
