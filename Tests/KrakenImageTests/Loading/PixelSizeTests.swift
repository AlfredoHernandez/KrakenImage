//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Testing

struct PixelSizeTests {
	@Test(arguments: [
		(CGSize(width: 100, height: 50), 1, PixelSize(width: 100, height: 50)),
		(CGSize(width: 100, height: 50), 3, PixelSize(width: 300, height: 150)),
		(CGSize(width: 33.1, height: 0.1), 2, PixelSize(width: 67, height: 1)),
	] as [(CGSize, CGFloat, PixelSize)])
	func `Multiplies the points by the scale and rounds up`(points: CGSize, scale: CGFloat, expected: PixelSize) {
		#expect(PixelSize(points: points, scale: scale) == expected)
	}

	@Test(arguments: [
		(PixelSize(width: 1, height: 64), PixelSize(width: 64, height: 64)),
		(PixelSize(width: 65, height: 96), PixelSize(width: 96, height: 96)),
		(PixelSize(width: 97, height: 128), PixelSize(width: 128, height: 128)),
		(PixelSize(width: 1170, height: 2532), PixelSize(width: 1536, height: 3072)),
	])
	func `Rounds each side up to the next step`(size: PixelSize, expected: PixelSize) {
		#expect(size.roundedUpToStep == expected)
		#expect(expected.roundedUpToStep == expected)
	}

	@Test(arguments: [0, -10, .infinity, -.infinity, .nan, .greatestFiniteMagnitude] as [CGFloat])
	func `Has no value when a side is not a positive number of pixels`(side: CGFloat) {
		#expect(PixelSize(points: CGSize(width: side, height: 10), scale: 2) == nil)
		#expect(PixelSize(points: CGSize(width: 10, height: side), scale: 2) == nil)
		#expect(PixelSize(points: CGSize(width: side, height: side), scale: 2) == nil)
	}

	@Test(arguments: [0, -1, .infinity, .nan] as [CGFloat])
	func `Has no value when the scale is not a positive number`(scale: CGFloat) {
		#expect(PixelSize(points: CGSize(width: 10, height: 10), scale: scale) == nil)
		#expect(PixelSize(points: CGSize(width: -10, height: -10), scale: scale) == nil)
	}
}
