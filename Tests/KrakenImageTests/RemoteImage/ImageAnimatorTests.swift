//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImageAnimatorTests {
	private let clock = TestClock()
	private let sut = ImageAnimator()

	@Test
	func `Shows each frame for its time and then starts again`() async throws {
		let image = try await makeImage(delays: [0.1, 0.2, 0.3])
		let playing = await startWaiting { await sut.play(image, on: clock) }

		var shown = [TestImage.Quadrant?]()
		var deadlines = [Duration?]()
		for _ in 0 ..< 4 {
			let deadline = await clock.nextDeadline()
			try shown.append(color(of: image))
			deadlines.append(deadline)
			try clock.advance(to: #require(deadline))
		}

		#expect(shown == [.red, .green, .blue, .red])
		#expect(deadlines == [.milliseconds(100), .milliseconds(300), .milliseconds(600), .milliseconds(700)])
		playing.cancel()
	}

	@Test
	func `Stays on the last frame after the last play`() async throws {
		let image = try await makeImage(delays: [0.1, 0.1, 0.1], playCount: 2)
		let playing = await startWaiting { await sut.play(image, on: clock) }

		for _ in 0 ..< 5 {
			try await clock.advance(to: #require(clock.nextDeadline()))
		}
		try await playing.value

		#expect(try color(of: image) == .blue)
	}

	@Test
	func `The next frame makes up for a small delay`() async throws {
		let image = try await makeImage(delays: [0.1, 0.1, 0.1])
		let playing = await startWaiting { await sut.play(image, on: clock) }
		try #require(await clock.nextDeadline() == .milliseconds(100))

		clock.advance(to: .milliseconds(150))

		#expect(await clock.nextDeadline() == .milliseconds(200))
		playing.cancel()
	}

	@Test
	func `A frame that shows late keeps its whole time`() async throws {
		let image = try await makeImage(delays: [0.1, 0.1, 0.1])
		let playing = await startWaiting { await sut.play(image, on: clock) }
		try #require(await clock.nextDeadline() == .milliseconds(100))

		clock.advance(to: .seconds(5))

		#expect(await clock.nextDeadline() == .milliseconds(5100))
		#expect(try color(of: image) == .green)
		playing.cancel()
	}

	@Test
	func `Shows the first frame of a new image, and of the same one when it stops`() async throws {
		let image = try await makeImage(delays: [0.1, 0.1, 0.1])
		let newImage = try await makeImage(delays: [0.1, 0.1, 0.1])
		let playing = await startWaiting { await sut.play(image, on: clock) }
		try await clock.advance(to: #require(clock.nextDeadline()))
		_ = await clock.nextDeadline()
		try #require(color(of: image) == .green)

		#expect(try color(of: newImage) == .red)

		playing.cancel()
		try await playing.value
		await sut.play(nil, on: clock)
		#expect(try color(of: image) == .red)
	}

	private func makeImage(delays: [Double], playCount: Int = 0) async throws -> DecodedImage {
		try await ImageDecoder.decode(TestImage.animatedData([.red, .green, .blue], delays: delays, playCount: playCount))
	}

	private func color(of image: DecodedImage) throws -> TestImage.Quadrant? {
		try TestImage.quadrants(of: sut.frame(of: image))[0]
	}
}
