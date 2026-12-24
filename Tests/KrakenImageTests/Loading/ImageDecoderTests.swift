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

		#expect(try TestImage.quadrants(of: image) == expected)
	}

	@Test
	func `Swaps width and height when the image is stored on its side`() async throws {
		let data = try TestImage.data(width: 40, height: 20, orientation: .right)

		let image = try await ImageDecoder.decode(data)

		#expect(image.width == 20)
		#expect(image.height == 40)
	}

	@Test(arguments: ["", "<html>Not found</html>"])
	func `Throws invalid image data when the data is not an image`(text: String) async {
		await #expect(throws: ImageLoadingError.invalidImageData) {
			try await ImageDecoder.decode(Data(text.utf8))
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
