//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers

struct ImageAnimationTests {
	@Test(arguments: [UTType.gif, .png])
	func `Has the delay of each frame`(type: UTType) async throws {
		let data = try TestImage.animatedData([.red, .green, .blue], delays: [0.05, 0.2, 0.1], type: type)

		let animation = try #require(await ImageDecoder.decode(data).animation)

		let milliseconds: [Int] = animation.delays.map { Int(($0 / Duration.milliseconds(1)).rounded()) }
		#expect(milliseconds == [50, 200, 100])
		#expect(animation.playCount == nil)
	}

	@Test
	func `A frame with almost no delay shows for a tenth of a second, as in browsers`() async throws {
		let data = try TestImage.animatedData([.red, .green, .blue], delays: [0, 0.01, 0.02])

		let animation = try #require(await ImageDecoder.decode(data).animation)

		let expected: [Duration] = [.milliseconds(100), .milliseconds(100), .milliseconds(20)]
		#expect(animation.delays == expected)
	}

	@Test(arguments: [(nil, 1), (0, nil), (3, 3)] as [(Int?, Int?)])
	func `Says how many times it plays`(stored: Int?, expected: Int?) async throws {
		let data = try TestImage.animatedData([.red, .green], delays: [0.1, 0.1], playCount: stored)

		let animation = try #require(await ImageDecoder.decode(data).animation)

		#expect(animation.playCount == expected)
	}

	@Test
	func `An image with one frame has no animation`() async throws {
		let data = try TestImage.animatedData([.red], delays: [0.1])

		let image = try await ImageDecoder.decode(data)

		#expect(image.animation == nil)
	}

	@Test(arguments: [(799, false), (800, true)])
	func `Plays only frames inside the limit`(limit: Int, isAnimated: Bool) async throws {
		let data = try TestImage.animatedData([.red, .green], width: 40, height: 20, delays: [0.1, 0.1])

		let image = try await ImageDecoder.decode(data, limits: PixelLimits(storedInAnimation: limit))

		#expect((image.animation != nil) == isAnimated)
	}

	/// Of 4 x 4 pixels: all red, then only the top left turns green, then only the bottom right turns blue.
	private static let gifWithPartialFrames = """
	R0lGODlhBAAEAIEAAP8AAAD/AAAA/////yH/C05FVFNDQVBFMi4wAwEAAAAh+QQECgAAACwAAAAABAAEAAACCgQIECBAgAABAgUAIfkEBAoAAAAs\
	AAAAAAIAAgAAAgNMmBQAIfkEBAoAAAAsAgACAAIAAgAAAgOUKBUAOw==
	"""

	@Test(arguments: [[0, 1, 2], [2]])
	func `A frame that changes only a part shows on top of the ones before`(indexes: [Int]) async throws {
		let data = try #require(Data(base64Encoded: Self.gifWithPartialFrames))
		let sut = try AnimationFrameDecoder(#require(await ImageDecoder.decode(data).animation))

		var lastFrame: CGImage?
		for index in indexes {
			lastFrame = await sut.frame(at: index)
		}

		#expect(try TestImage.quadrants(of: #require(lastFrame)) == [.green, .red, .red, .blue])
	}

	@Test
	func `Its frames have the size of the first one`() async throws {
		let data = try TestImage.animatedData([.red, .green], width: 40, height: 20, delays: [0.1, 0.1])
		let image = try await ImageDecoder.decode(data, covering: PixelSize(width: 20, height: 10))
		let animation = try #require(image.animation)

		let frame = try #require(await AnimationFrameDecoder(animation).frame(at: 1))

		#expect(frame.width == 20)
		#expect(frame.height == 10)
		#expect(try TestImage.quadrants(of: frame) == [.green, .green, .green, .green])
	}
}
