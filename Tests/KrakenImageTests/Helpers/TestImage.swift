//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

/// An image split in four quadrants, each with its own color, so a test can see how it was turned.
enum TestImage {
	enum Quadrant: CaseIterable {
		case red
		case green
		case blue
		case white

		fileprivate var components: [CGFloat] {
			switch self {
			case .red: [1, 0, 0, 1]
			case .green: [0, 1, 0, 1]
			case .blue: [0, 0, 1, 1]
			case .white: [1, 1, 1, 1]
			}
		}
	}

	/// The stored pixels are red and green in the top row, blue and white in the bottom row.
	static func data(
		width: Int = 40,
		height: Int = 20,
		orientation: CGImagePropertyOrientation = .up,
		dpi: CGSize = CGSize(width: 72, height: 72),
		type: UTType = .tiff,
	) throws -> Data {
		let context = try makeContext(width: width, height: height)
		let size = CGSize(width: width / 2, height: height / 2)
		let origins: [(Quadrant, CGPoint)] = [
			(.red, CGPoint(x: 0, y: size.height)),
			(.green, CGPoint(x: size.width, y: size.height)),
			(.blue, .zero),
			(.white, CGPoint(x: size.width, y: 0)),
		]
		for (quadrant, origin) in origins {
			try context.setFillColor(#require(CGColor(colorSpace: colorSpace(), components: quadrant.components)))
			context.fill(CGRect(origin: origin, size: size))
		}
		let properties: [CFString: Any] = [
			kCGImagePropertyOrientation: orientation.rawValue,
			kCGImagePropertyDPIWidth: dpi.width,
			kCGImagePropertyDPIHeight: dpi.height,
		]
		return try encode(#require(context.makeImage()), properties: properties, type: type)
	}

	/// Each frame has one color. Without a play count, the file does not say it.
	static func animatedData(
		_ colors: [Quadrant],
		width: Int = 40,
		height: Int = 20,
		delays: [Double],
		playCount: Int? = 0,
		type: UTType = .gif,
	) throws -> Data {
		let data = NSMutableData()
		let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, colors.count, nil))
		let isGIF = type == .gif
		let dictionary = isGIF ? kCGImagePropertyGIFDictionary : kCGImagePropertyPNGDictionary
		if let playCount {
			let key = isGIF ? kCGImagePropertyGIFLoopCount : kCGImagePropertyAPNGLoopCount
			CGImageDestinationSetProperties(destination, [dictionary: [key: playCount]] as CFDictionary)
		}
		for (color, delay) in zip(colors, delays) {
			let context = try makeContext(width: width, height: height)
			try context.setFillColor(#require(CGColor(colorSpace: colorSpace(), components: color.components)))
			context.fill(CGRect(x: 0, y: 0, width: width, height: height))
			let key = isGIF ? kCGImagePropertyGIFDelayTime : kCGImagePropertyAPNGDelayTime
			try CGImageDestinationAddImage(destination, #require(context.makeImage()), [dictionary: [key: delay]] as CFDictionary)
		}
		try #require(CGImageDestinationFinalize(destination))
		return data as Data
	}

	/// An image that `data` made once. On an Intel Mac, tests that encode HEIC in parallel can block each other forever.
	static func storedHEIC(_ name: String) throws -> Data {
		// Not a resource: the test target would get a `Bundle.module` that hides the one of the library.
		try Data(contentsOf: URL(filePath: "../Fixtures/\(name).heic", relativeTo: URL(filePath: #filePath)))
	}

	/// ImageIO opens a PDF but does not say its size in pixels.
	static func pdf(width: Int, height: Int) throws -> Data {
		let data = NSMutableData()
		var page = CGRect(x: 0, y: 0, width: width, height: height)
		let context = try #require(CGDataConsumer(data: data).flatMap { CGContext(consumer: $0, mediaBox: &page, nil) })
		context.beginPDFPage(nil)
		context.endPDFPage()
		context.closePDF()
		return data as Data
	}

	/// The colors at the top left, top right, bottom left and bottom right, in that order.
	static func quadrants(of image: CGImage) throws -> [Quadrant?] {
		let context = try makeContext(width: image.width, height: image.height)
		context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
		let pixels = try #require(context.data).bindMemory(to: UInt8.self, capacity: context.bytesPerRow * image.height)
		let columns = [image.width / 4, image.width * 3 / 4]
		let rows = [image.height / 4, image.height * 3 / 4]
		return rows.flatMap { row in
			columns.map { column in
				let offset = row * context.bytesPerRow + column * 4
				let isLit = (0 ..< 3).map { pixels[offset + $0] > 127 }
				return Quadrant.allCases.first { $0.components.prefix(3).map { $0 == 1 } == isLit }
			}
		}
	}

	private static func makeContext(width: Int, height: Int) throws -> CGContext {
		try #require(CGContext(
			data: nil,
			width: width,
			height: height,
			bitsPerComponent: 8,
			bytesPerRow: 0,
			space: colorSpace(),
			bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
		))
	}

	private static func colorSpace() throws -> CGColorSpace {
		try #require(CGColorSpace(name: CGColorSpace.sRGB))
	}

	private static func encode(_ image: CGImage, properties: [CFString: Any], type: UTType) throws -> Data {
		let data = NSMutableData()
		let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
		CGImageDestinationAddImage(destination, image, properties as CFDictionary)
		try #require(CGImageDestinationFinalize(destination))
		return data as Data
	}
}
