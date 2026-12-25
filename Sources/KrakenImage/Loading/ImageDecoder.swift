//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import ImageIO
import UniformTypeIdentifiers

enum ImageDecoder {
	/// The image is upright and already decoded, so drawing it does no decoding on the main thread. It keeps its
	/// aspect ratio and covers both sides of the target. When it is smaller, or there is no target, it has its full size,
	/// or the largest one inside the limit.
	///
	/// Throws `ImageLoadingError`, or `CancellationError` when the calling task is cancelled.
	@concurrent
	static func decode(_ data: Data, covering target: PixelSize? = nil, limits: PixelLimits = PixelLimits()) async throws -> DecodedImage {
		try Task.checkCancellation()
		guard
			let source = CGImageSourceCreateWithData(data as CFData, nil),
			let image = try image(from: source, covering: target, limits: limits)
		else {
			throw ImageLoadingError.invalidImageData
		}
		let longestSide = max(image.width, image.height)
		guard let animation = ImageAnimation(data: data, source: source, longestSide: longestSide, limits: limits) else { return image }
		return DecodedImage(image.cgImage, scale: image.scale, isLargest: image.isLargest, animation: animation)
	}

	static func frame(at index: Int, of source: CGImageSource, longestSide: Int) -> CGImage? {
		// ImageIO applies the orientation only to thumbnails. Without a maximum size, it limits the longest side to 10,000
		// pixels in most formats.
		let options: [CFString: Any] = [
			kCGImageSourceCreateThumbnailFromImageAlways: true,
			kCGImageSourceCreateThumbnailWithTransform: true,
			kCGImageSourceShouldCacheImmediately: true,
			kCGImageSourceThumbnailMaxPixelSize: longestSide,
		]
		return CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary)
	}

	private static func image(from source: CGImageSource, covering target: PixelSize?, limits: PixelLimits) throws -> DecodedImage? {
		let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
		guard let size = uprightSize(from: properties) else {
			return image(from: source, longestSide: Int(Double(limits.decoded).squareRoot()), fullSide: nil)
		}
		let isGIF = CGImageSourceGetType(source) as String? == UTType.gif.identifier
		guard size.pixelCount <= Double(isGIF ? limits.storedInGIF : limits.stored) else { throw ImageLoadingError.tooManyPixels }

		let fullSide = max(size.width, size.height)
		let sideAtLimit = (Double(limits.decoded) * sideRatio(of: size, properties: properties)).squareRoot()
		let longestSide = Int(min(Double(fullSide), sideAtLimit))
		guard let target else { return image(from: source, longestSide: longestSide, fullSide: fullSide) }

		var side = scale(fullSide, of: size, toCover: target, limit: longestSide)
		// The image can be too short, because ImageIO rounds down and also changes the shape when the pixels are not
		// square. Then the next side is always longer, so the loop ends.
		while side < longestSide, let image = image(from: source, longestSide: side, fullSide: fullSide, isLargest: false) {
			if target.isCovered(by: image) {
				return image
			}
			side = scale(side, of: PixelSize(width: image.width, height: image.height), toCover: target, limit: longestSide)
		}
		return image(from: source, longestSide: longestSide, fullSide: fullSide)
	}

	private static func scale(_ side: Int, of size: PixelSize, toCover target: PixelSize, limit: Int) -> Int {
		let coveringWidth = Double(side) * Double(target.width) / Double(size.width)
		let coveringHeight = Double(side) * Double(target.height) / Double(size.height)
		return Int(min(max(coveringWidth, coveringHeight).rounded(.up), Double(limit)))
	}

	/// The long side divided by the short one in the decoded image. Some versions of ImageIO make the pixels square and
	/// others do not, so this is the smaller of both ratios, which never lets too many pixels through.
	private static func sideRatio(of size: PixelSize, properties: [CFString: Any]) -> Double {
		let storedRatio = Double(max(size.width, size.height)) / Double(min(size.width, size.height))
		guard
			let dpiWidth = properties[kCGImagePropertyDPIWidth] as? Double, dpiWidth > 0,
			let dpiHeight = properties[kCGImagePropertyDPIHeight] as? Double, dpiHeight > 0,
			let width = properties[kCGImagePropertyPixelWidth] as? Double,
			let height = properties[kCGImagePropertyPixelHeight] as? Double
		else {
			return storedRatio
		}
		let squareRatio = (width / dpiWidth) / (height / dpiHeight)
		return min(storedRatio, max(squareRatio, 1 / squareRatio))
	}

	/// Nil for a format without a size in pixels, such as PDF.
	private static func uprightSize(from properties: [CFString: Any]) -> PixelSize? {
		guard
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

	private static func image(from source: CGImageSource, longestSide: Int, fullSide: Int?, isLargest: Bool = true) -> DecodedImage? {
		frame(at: 0, of: source, longestSide: longestSide).map { image in
			let scale = fullSide.map { CGFloat(max(image.width, image.height)) / CGFloat($0) } ?? 1
			return DecodedImage(image, scale: scale, isLargest: isLargest)
		}
	}
}
