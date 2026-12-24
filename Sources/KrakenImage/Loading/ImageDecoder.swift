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
			let image = downsampledImage(from: source, covering: target) ?? fullSizeImage(from: source)
		else {
			throw ImageLoadingError.invalidImageData
		}
		return image
	}

	private static func downsampledImage(from source: CGImageSource, covering target: PixelSize?) -> CGImage? {
		guard let target, let size = uprightSize(of: source) else { return nil }
		// ImageIO can round a side down, one pixel below the target.
		for extraPixels in 0 ... 1 {
			guard
				let longestSide = longestSide(of: size, covering: target, extraPixels: extraPixels),
				let image = image(from: source, longestSide: longestSide)
			else {
				return nil
			}
			if target.isCovered(by: image) {
				return image
			}
		}
		return nil
	}

	private static func fullSizeImage(from source: CGImageSource) -> CGImage? {
		// Without a maximum size, ImageIO limits the longest side to 10,000 pixels in most formats.
		image(from: source, longestSide: uprightSize(of: source).map { max($0.width, $0.height) })
	}

	private static func uprightSize(of source: CGImageSource) -> PixelSize? {
		guard
			let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
			let width = properties[kCGImagePropertyPixelWidth] as? Int,
			let height = properties[kCGImagePropertyPixelHeight] as? Int
		else {
			return nil
		}
		let orientation = (properties[kCGImagePropertyOrientation] as? UInt32).flatMap(CGImagePropertyOrientation.init)
		return switch orientation {
		case .leftMirrored, .right, .rightMirrored, .left: PixelSize(width: height, height: width)
		default: PixelSize(width: width, height: height)
		}
	}

	/// Nil when the image would not get smaller.
	private static func longestSide(of size: PixelSize, covering target: PixelSize, extraPixels: Int) -> Int? {
		guard target.width < size.width, target.height < size.height else { return nil }
		let longestSide = Double(max(size.width, size.height))
		let coveringWidth = longestSide * Double(target.width + extraPixels) / Double(size.width)
		let coveringHeight = longestSide * Double(target.height + extraPixels) / Double(size.height)
		return Int(max(coveringWidth, coveringHeight).rounded(.up))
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
