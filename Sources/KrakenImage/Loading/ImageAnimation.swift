//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import ImageIO

/// Keeps the data and not the frames, which can take hundreds of megabytes.
struct ImageAnimation {
	private struct Format {
		let dictionary: CFString
		let unclampedDelay: CFString
		let delay: CFString
		let loopCount: CFString
	}

	private static var formats: [Format] {
		[
			Format(
				dictionary: kCGImagePropertyGIFDictionary,
				unclampedDelay: kCGImagePropertyGIFUnclampedDelayTime,
				delay: kCGImagePropertyGIFDelayTime,
				loopCount: kCGImagePropertyGIFLoopCount,
			),
			Format(
				dictionary: kCGImagePropertyPNGDictionary,
				unclampedDelay: kCGImagePropertyAPNGUnclampedDelayTime,
				delay: kCGImagePropertyAPNGDelayTime,
				loopCount: kCGImagePropertyAPNGLoopCount,
			),
			Format(
				dictionary: kCGImagePropertyWebPDictionary,
				unclampedDelay: kCGImagePropertyWebPUnclampedDelayTime,
				delay: kCGImagePropertyWebPDelayTime,
				loopCount: kCGImagePropertyWebPLoopCount,
			),
			Format(
				dictionary: kCGImagePropertyHEICSDictionary,
				unclampedDelay: kCGImagePropertyHEICSUnclampedDelayTime,
				delay: kCGImagePropertyHEICSDelayTime,
				loopCount: kCGImagePropertyHEICSLoopCount,
			),
		]
	}

	let data: Data
	/// The time that each frame shows. It has two frames or more.
	let delays: [Duration]
	/// Nil repeats without end.
	let playCount: Int?
	/// Every frame has the size of the first one.
	let longestSide: Int

	/// Nil for an image that does not move, such as a file with several pages, or whose frames have too many pixels.
	init?(data: Data, source: CGImageSource, longestSide: Int, limits: PixelLimits) {
		let frameCount = CGImageSourceGetCount(source)
		guard frameCount > 1 else { return nil }
		let firstFrame = Self.properties(of: source, frame: 0)
		guard
			let format = Self.formats.first(where: { Self.storedDelay(in: firstFrame, format: $0) != nil }),
			let width = firstFrame[kCGImagePropertyPixelWidth] as? Int,
			let height = firstFrame[kCGImagePropertyPixelHeight] as? Int,
			Double(width) * Double(height) <= Double(limits.storedInAnimation)
		else {
			return nil
		}
		self.data = data
		self.longestSide = longestSide
		delays = (0 ..< frameCount).map { frame in
			let seconds = Self.storedDelay(in: Self.properties(of: source, frame: frame), format: format) ?? 0
			// Browsers do the same, so many files have a delay of zero that nobody noticed.
			return seconds < 0.011 ? .milliseconds(100) : .seconds(seconds)
		}
		let container = CGImageSourceCopyProperties(source, nil) as? [CFString: Any]
		let loopCount = (container?[format.dictionary] as? [CFString: Any])?[format.loopCount] as? Int ?? 1
		playCount = loopCount == 0 ? nil : loopCount
	}

	private static func properties(of source: CGImageSource, frame: Int) -> [CFString: Any] {
		CGImageSourceCopyPropertiesAtIndex(source, frame, nil) as? [CFString: Any] ?? [:]
	}

	private static func storedDelay(in properties: [CFString: Any], format: Format) -> Double? {
		let dictionary = properties[format.dictionary] as? [CFString: Any]
		return dictionary?[format.unclampedDelay] as? Double ?? dictionary?[format.delay] as? Double
	}
}
