//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import SwiftUI
import Testing

/// They fail on a Mac with Reduce Motion, or with Animated Images turned off.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RemoteImageAnimationTests {
	@MainActor
	@Observable
	final class Settings {
		var isAnimationDisabled = false
	}

	private let clock = TestClock()
	private let phases = PhaseRecorder()
	private let settings = Settings()

	@Test
	func `Shows the next frame when the time of the first one ends`() async throws {
		let sut = try await makeSUT()
		try #require(await clock.nextDeadline() == .milliseconds(100))
		#expect(try phases.shownColor() == .red)

		clock.advance(to: .milliseconds(100))

		#expect(try await phases.wait(for: .green))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Goes back to the first frame when the animation is disabled`() async throws {
		let sut = try await makeSUT()
		try await clock.advance(to: #require(clock.nextDeadline()))
		try #require(await phases.wait(for: .green))

		settings.isAnimationDisabled = true

		#expect(try await phases.wait(for: .red))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Stops when the view goes away`() async throws {
		let sut = try await makeSUT()
		try #require(await clock.nextDeadline() != nil)

		sut.screen.isShown = false

		#expect(await clock.waitUntilNobodySleeps())
	}

	private func makeSUT() async throws -> HostedScreen {
		let data = try TestImage.animatedData([.red, .green, .blue], delays: [0.1, 0.1, 0.1])
		let url = try #require(URL(string: "https://example.com/animated.gif"))
		return HostedScreen(url: url, loader: ImageDataLoaderStub(data: data)) { [clock, phases, settings] screen in
			RemoteImage(url: screen.url) { phase in phases.record(phase) }
				.imageAnimationDisabled(settings.isAnimationDisabled)
				.environment(\.imageAnimationClock, clock)
		}
	}
}

private extension PhaseRecorder {
	func shownColor() throws -> TestImage.Quadrant? {
		try shownImage.map { try TestImage.quadrants(of: $0)[0] } ?? nil
	}

	func wait(for color: TestImage.Quadrant) async throws -> Bool {
		repeat {
			if try shownColor() == color {
				return true
			}
		} while await wait(for: .success)
		return false
	}
}
#endif
