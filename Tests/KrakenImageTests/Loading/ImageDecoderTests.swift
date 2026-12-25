//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

struct ImageDecoderTests {
	@Test(arguments: [UTType.png, .jpeg, .tiff, .gif])
	func `Delivers the image at its full size`(type: UTType) async throws {
		let data = try TestImage.data(width: 1200, height: 800, type: type)

		let image = try await ImageDecoder.decode(data)

		#expect(image.width == 1200)
		#expect(image.height == 800)
	}

	@Test(arguments: [
		(CGImagePropertyOrientation.up, [TestImage.Quadrant.red, .green, .blue, .white]),
		(.upMirrored, [.green, .red, .white, .blue]),
		(.down, [.white, .blue, .green, .red]),
		(.downMirrored, [.blue, .white, .red, .green]),
		(.leftMirrored, [.red, .blue, .green, .white]),
		(.right, [.blue, .red, .white, .green]),
		(.rightMirrored, [.white, .green, .blue, .red]),
		(.left, [.green, .white, .red, .blue]),
	])
	func `Delivers an upright image for each orientation`(
		orientation: CGImagePropertyOrientation,
		expected: [TestImage.Quadrant],
	) async throws {
		let data = try TestImage.data(orientation: orientation)

		let image = try await ImageDecoder.decode(data)

		#expect(try TestImage.quadrants(of: image.cgImage) == expected)
	}

	@Test
	func `Swaps width and height when the image is stored on its side`() async throws {
		let data = try TestImage.data(width: 40, height: 20, orientation: .right)

		let image = try await ImageDecoder.decode(data)

		#expect(image.width == 20)
		#expect(image.height == 40)
	}

	@Test(arguments: [
		(source: PixelSize(width: 1200, height: 800), target: PixelSize(width: 300, height: 300), expected: PixelSize(width: 450, height: 300)),
		(source: PixelSize(width: 800, height: 1200), target: PixelSize(width: 300, height: 300), expected: PixelSize(width: 300, height: 450)),
		(source: PixelSize(width: 1200, height: 800), target: PixelSize(width: 300, height: 200), expected: PixelSize(width: 300, height: 200)),
		(source: PixelSize(width: 3000, height: 30), target: PixelSize(width: 15, height: 15), expected: PixelSize(width: 1500, height: 15)),
		(source: PixelSize(width: 30, height: 3000), target: PixelSize(width: 15, height: 15), expected: PixelSize(width: 15, height: 1500)),
	])
	func `Delivers the smallest image that covers the target`(source: PixelSize, target: PixelSize, expected: PixelSize) async throws {
		for type in [UTType.png, .jpeg, .tiff] {
			let data = try TestImage.data(width: source.width, height: source.height, type: type)

			let image = try await ImageDecoder.decode(data, covering: target)

			#expect(PixelSize(width: image.width, height: image.height) == expected)
		}
	}

	@Test(arguments: [CGImagePropertyOrientation.leftMirrored, .right, .rightMirrored, .left])
	func `Covers the target with the upright sides of an image stored on its side`(orientation: CGImagePropertyOrientation) async throws {
		let data = try TestImage.data(width: 1200, height: 800, orientation: orientation)
		let fullSizeImage = try await ImageDecoder.decode(data)

		let image = try await ImageDecoder.decode(data, covering: PixelSize(width: 100, height: 600))

		#expect(image.width == 400)
		#expect(image.height == 600)
		#expect(try TestImage.quadrants(of: image.cgImage) == TestImage.quadrants(of: fullSizeImage.cgImage))
	}

	@Test(arguments: [
		PixelSize(width: 1200, height: 800),
		PixelSize(width: 2400, height: 1600),
		PixelSize(width: 1201, height: 10),
		PixelSize(width: 10, height: 801),
		PixelSize(width: .max, height: 10),
		PixelSize(width: .max, height: .max),
	])
	func `Never enlarges the image`(target: PixelSize) async throws {
		let data = try TestImage.data(width: 1200, height: 800)

		let image = try await ImageDecoder.decode(data, covering: target)

		#expect(image.width == 1200)
		#expect(image.height == 800)
	}

	@Test(arguments: [CGImagePropertyOrientation.up, .right], [73, 144])
	func `Covers the target with a small image when the pixels are not square`(orientation: CGImagePropertyOrientation, dpiHeight: Int) async throws {
		let dpi = CGSize(width: 72, height: dpiHeight)
		let images = try [
			TestImage.data(width: 1200, height: 800, orientation: orientation, dpi: dpi, type: .png),
			TestImage.data(width: 1200, height: 800, orientation: orientation, dpi: dpi, type: .jpeg),
			TestImage.storedHEIC("1200x800-orientation\(orientation.rawValue)-dpi72x\(dpiHeight)"),
		]
		for data in images {
			let image = try await ImageDecoder.decode(data, covering: PixelSize(width: 100, height: 100))

			#expect(min(image.width, image.height) >= 100)
			#expect(max(image.width, image.height) <= 310)
		}
	}

	@Test(arguments: [nil, PixelSize(width: 900, height: 100)])
	func `Delivers every pixel of an image with a side longer than 10,000 pixels`(target: PixelSize?) async throws {
		let data = try TestImage.data(width: 800, height: 15000, type: .jpeg)

		let image = try await ImageDecoder.decode(data, covering: target)

		#expect(image.width == 800)
		#expect(image.height == 15000)
	}

	@Test(arguments: [
		(source: PixelSize(width: 753, height: 639), target: PixelSize(width: 377, height: 59), type: UTType.jpeg),
		(source: PixelSize(width: 87, height: 631), target: PixelSize(width: 19, height: 19), type: .jpeg),
		(source: PixelSize(width: 39, height: 254), target: PixelSize(width: 4, height: 15), type: .png),
	])
	func `Covers the target when ImageIO rounds a side down`(source: PixelSize, target: PixelSize, type: UTType) async throws {
		let data = try TestImage.data(width: source.width, height: source.height, type: type)

		let image = try await ImageDecoder.decode(data, covering: target)

		#expect(image.width >= target.width)
		#expect(image.height >= target.height)
		#expect(image.width < source.width)
	}

	@Test
	func `Delivers the full size when ImageIO cannot make a smaller image`() async throws {
		let data = try TestImage.storedHEIC("546x4")

		let image = try await ImageDecoder.decode(data, covering: PixelSize(width: 100, height: 1))

		#expect(image.width == 546)
		#expect(image.height == 4)
	}

	@Test(arguments: [nil, PixelSize(width: 1000, height: 100)])
	func `Shrinks an image that would have more decoded pixels than the limit`(target: PixelSize?) async throws {
		let data = try TestImage.data(width: 1200, height: 800)

		let image = try await ImageDecoder.decode(data, covering: target, limits: PixelLimits(decoded: 240_000))

		#expect(image.width == 600)
		#expect(image.height == 400)
	}

	@Test
	func `Covers a small target when the image has more pixels than the decoded limit`() async throws {
		let data = try TestImage.data(width: 1200, height: 800)

		let image = try await ImageDecoder.decode(data, covering: PixelSize(width: 300, height: 200), limits: PixelLimits(decoded: 240_000))

		#expect(image.width == 300)
		#expect(image.height == 200)
	}

	/// macOS 27 stretches the short side of these images, and macOS 26 does not.
	@Test(arguments: [100, 1000], [nil, PixelSize(width: 1000, height: 1000)])
	func `Limits the pixels of an image whose pixels are not square`(width: Int, target: PixelSize?) async throws {
		let data = try TestImage.data(width: width, height: 1000, dpi: CGSize(width: 72, height: 720), type: .png)

		let image = try await ImageDecoder.decode(data, covering: target, limits: PixelLimits(decoded: 250_000))

		#expect(image.width * image.height <= 250_000)
		#expect(max(image.width, image.height) >= 500)
	}

	@Test
	func `Limits the pixels of an image that does not say its size`() async throws {
		let data = try TestImage.pdf(width: 1000, height: 1000)

		let image = try await ImageDecoder.decode(data, limits: PixelLimits(decoded: 250_000))

		#expect(image.width == 500)
		#expect(image.height == 500)
	}

	@Test
	func `Throws too many pixels for a GIF with a lower limit`() async throws {
		let limits = PixelLimits(stored: 800, storedInGIF: 799)

		await #expect(throws: ImageLoadingError.tooManyPixels) {
			try await ImageDecoder.decode(TestImage.data(width: 40, height: 20, type: .gif), limits: limits)
		}
		#expect(try await ImageDecoder.decode(TestImage.data(width: 40, height: 20, type: .png), limits: limits).width == 40)
	}

	@Test(arguments: [nil, PixelSize(width: 10, height: 10)])
	func `Throws too many pixels when the stored image has more than the limit`(target: PixelSize?) async throws {
		let data = try TestImage.data(width: 40, height: 20)

		await #expect(throws: ImageLoadingError.tooManyPixels) {
			try await ImageDecoder.decode(data, covering: target, limits: PixelLimits(stored: 799))
		}
		#expect(try await ImageDecoder.decode(data, limits: PixelLimits(stored: 800)).width == 40)
	}

	@Test
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	@MainActor
	func `Decodes outside the main actor when the main actor asks`() async throws {
		let data = try TestImage.data()
		let executor = TaskExecutorSpy()

		_ = try await withTaskExecutorPreference(executor) {
			try await ImageDecoder.decode(data)
		}

		#expect(executor.jobCount > 0)
	}

	@Test(arguments: ["", "<html>Not found</html>"], [nil, PixelSize(width: 10, height: 10)])
	func `Throws invalid image data when the data is not an image`(text: String, target: PixelSize?) async {
		await #expect(throws: ImageLoadingError.invalidImageData) {
			try await ImageDecoder.decode(Data(text.utf8), covering: target)
		}
	}

	@Test
	func `Throws cancellation when the task is cancelled before decoding`() async throws {
		let data = try TestImage.data()

		let decoding = Task {
			withUnsafeCurrentTask { $0?.cancel() }
			return try await ImageDecoder.decode(data)
		}

		await #expect(throws: CancellationError.self) {
			try await decoding.value
		}
	}
}
