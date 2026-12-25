//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RemoteImageCacheTests {
	private let url = URL(filePath: "/any")

	@Test
	func `Shows a cached image from the first phase when the view comes back`() async throws {
		let (sut, loader, phases) = makeSUT()
		try await loadFirstImage(with: loader, phases: phases)
		let earlierPhases = phases.recordedNames.count
		sut.screen.isShown = false
		sut.view.layOut()

		sut.screen.isShown = true
		sut.view.layOut()

		try #require(phases.recordedNames.count > earlierPhases)
		#expect(phases.recordedNames.dropFirst(earlierPhases).allSatisfy { $0 == .success })
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Shows a cached image from the first phase when the URL changes to it`() async throws {
		let (sut, loader, phases) = makeSUT()
		try await loadFirstImage(with: loader, phases: phases)
		sut.screen.url = URL(filePath: "/other")
		try #require(await loader.wait(for: .started(URL(filePath: "/other"))))
		let earlierPhases = phases.recordedNames.count

		sut.screen.url = url
		sut.view.layOut()

		#expect(phases.recordedNames.dropFirst(earlierPhases).first == .success)
		loader.complete(at: 1, with: CancellationError())
	}

	@Test
	func `Shows the cached image of a different loader and cancels the load in flight`() async throws {
		let (sut, oldLoader, phases) = makeSUT()
		let newLoader = try ImageDataLoaderStub(data: TestImage.data(width: 60))
		_ = try await ImagePipeline(loader: newLoader, cache: sut.screen.cache).image(for: ImageRequest(url: url, targetSize: nil))
		try #require(await oldLoader.wait(for: .started(url)))

		sut.screen.loader = newLoader

		try #require(await phases.wait(for: .success))
		#expect(phases.imageSize?.width == 60)
		#expect(await oldLoader.wait(for: .cancelled(url)))
		oldLoader.complete(with: CancellationError())
	}

	@Test
	func `Two views with the same URL make one request`() async throws {
		let loader = ImageDataLoaderSpy()
		let phases = [PhaseRecorder(), PhaseRecorder()]
		let sut = HostedScreen(url: url, loader: loader) { screen in
			ForEach(phases.indices, id: \.self) { index in
				RemoteImage(url: screen.url) { phases[index].record($0) }
			}
		}
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data())

		for recorder in phases {
			#expect(await recorder.wait(for: .success))
		}
		#expect(loader.requestedURLs == [url])
		withExtendedLifetime(sut) {}
	}

	@Test
	func `A new target size during the first load keeps the download`() async throws {
		let (sut, loader, phases) = makeSUT(targetSize: CGSize(width: 10, height: 10))
		try #require(await loader.wait(for: .started(url)))
		let download = try #require(sut.screen.cache.store.downloads.running.values.first)
		let firstWaiters = Set(download.waiters.keys)

		sut.screen.targetSize = CGSize(width: 20, height: 20)
		// No event says when the new load joins the download. If the download ends first, that load starts another.
		while firstWaiters.isSuperset(of: download.waiters.keys), loader.requestedURLs.count == 1, !Task.isCancelled {
			await Task.yield()
		}
		try #require(loader.requestedURLs == [url])
		try loader.complete(with: TestImage.data(width: 400, height: 200))

		#expect(await phases.waitForImage(of: CGSize(width: 40, height: 20)))
		#expect(!phases.recordedNames.contains(.failure))
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Views without a cache make their own requests and show loading first`() async throws {
		let loader = ImageDataLoaderSpy()
		let phases = [PhaseRecorder(), PhaseRecorder()]
		let sut = HostedScreen(url: url, loader: loader) { screen in
			ForEach(phases.indices, id: \.self) { index in
				RemoteImage(url: screen.url) { phases[index].record($0) }
			}
			.imageCacheDisabled()
		}
		try #require(await loader.wait(for: .started(url)))
		try #require(await loader.wait(for: .started(url)))
		for index in phases.indices {
			try loader.complete(at: index, with: TestImage.data())
		}
		for recorder in phases {
			try #require(await recorder.wait(for: .success))
		}
		let earlierPhases = phases[0].recordedNames.count

		sut.screen.isShown = false
		sut.view.layOut()
		sut.screen.isShown = true
		sut.view.layOut()

		#expect(phases[0].recordedNames.dropFirst(earlierPhases).first == .loading)
	}

	@Test
	func `Turns the cache on again for a part of the views`() async throws {
		let loader = ImageDataLoaderSpy()
		let phases = [PhaseRecorder(), PhaseRecorder()]
		let sut = HostedScreen(url: url, loader: loader) { screen in
			ForEach(phases.indices, id: \.self) { index in
				RemoteImage(url: screen.url) { phases[index].record($0) }
			}
			.imageCacheDisabled(false)
			.imageCacheDisabled()
		}
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data())

		for recorder in phases {
			#expect(await recorder.wait(for: .success))
		}
		#expect(loader.requestedURLs == [url])
		withExtendedLifetime(sut) {}
	}

	private func makeSUT(targetSize: CGSize? = nil) -> (sut: HostedScreen, loader: ImageDataLoaderSpy, phases: PhaseRecorder) {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, targetSize: targetSize, loader: loader) { screen in
			RemoteImage(url: screen.url, targetSize: screen.targetSize) { phases.record($0) }
		}
		return (sut, loader, phases)
	}

	private func loadFirstImage(with loader: ImageDataLoaderSpy, phases: PhaseRecorder) async throws {
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data())
		try #require(await phases.wait(for: .success))
	}
}
#endif
