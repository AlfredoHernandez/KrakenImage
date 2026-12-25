//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PrefetchImagesTests {
	private let url = URL(filePath: "/any")
	private let otherURL = URL(filePath: "/other")

	@Test(arguments: [
		(targetSize: nil, expected: CGSize(width: 400, height: 200)),
		(targetSize: CGSize(width: 10, height: 10), expected: CGSize(width: 20, height: 10)),
	] as [(targetSize: CGSize?, expected: CGSize)])
	func `A view with the same URL and target size shows its image from the first phase`(targetSize: CGSize?, expected: CGSize) async throws {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let urls = [url, otherURL, URL(filePath: "/last")]
		let sut = HostedScreen(url: nil, targetSize: targetSize, displayScale: 3, loader: loader) { screen in
			RemoteImage(url: screen.url, targetSize: screen.targetSize) { phases.record($0) }
				.prefetchImages(urls, targetSize: screen.targetSize)
		}
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 400, height: 200))
		try #require(await loader.wait(for: .started(urls[2])))
		try #require(phases.recordedNames.allSatisfy { $0 == .empty })
		let earlierPhases = phases.recordedNames.count

		sut.screen.url = url
		sut.view.layOut()

		#expect(phases.recordedNames.dropFirst(earlierPhases).first == .success)
		#expect(phases.imageSize == expected)
	}

	@Test
	func `Follows the URLs when they change`() async throws {
		let (sut, loader) = makeSUT()
		try #require(await loader.wait(for: .started(url)))

		sut.screen.url = otherURL

		#expect(await loader.wait(forAll: [.cancelled(url), .started(otherURL)]))
	}

	@Test
	func `Stops when the view goes away and starts again when it comes back`() async throws {
		let (sut, loader) = makeSUT()
		try #require(await loader.wait(for: .started(url)))

		sut.screen.isShown = false
		try #require(await loader.wait(for: .cancelled(url)))
		sut.screen.isShown = true

		#expect(await loader.wait(for: .started(url)))
	}

	@Test
	func `Loads nothing when the view goes away before it starts`() async throws {
		let (sut, loader) = makeSUT()

		sut.screen.isShown = false
		sut.view.layOut()

		let (next, nextLoader) = makeSUT()
		try #require(await nextLoader.wait(for: .started(url)))
		#expect(loader.requestedURLs.isEmpty)
		withExtendedLifetime(next) {}
	}

	@Test
	func `Loads only while the cache is on`() async throws {
		let (sut, loader) = makeSUT()
		try #require(await loader.wait(for: .started(url)))

		sut.screen.isCacheDisabled = true
		try #require(await loader.wait(for: .cancelled(url)))
		#expect(loader.requestedURLs == [url])
		sut.screen.isCacheDisabled = false

		#expect(await loader.wait(for: .started(url)))
	}

	private func makeSUT() -> (sut: HostedScreen, loader: ImageDataLoaderSpy) {
		let loader = ImageDataLoaderSpy()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			Color.clear.prefetchImages([screen.url].compactMap(\.self))
		}
		return (sut, loader)
	}
}
#endif
