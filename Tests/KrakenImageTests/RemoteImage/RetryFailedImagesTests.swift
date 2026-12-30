//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RetryFailedImagesTests {
	private struct AnyError: Error {}

	private let urls = [URL(filePath: "/first"), URL(filePath: "/second"), URL(filePath: "/third")]

	@Test(arguments: [false, true])
	func `Loads every failed image again and leaves the loaded one alone`(isCacheDisabled: Bool) async throws {
		let (sut, loader, phases) = makeSUT(isCacheDisabled: isCacheDisabled)
		try await waitForStart(of: urls, in: loader)
		loader.complete(urls[0], with: .failure(AnyError()))
		loader.complete(urls[1], with: .failure(AnyError()))
		try loader.complete(urls[2], with: .success(TestImage.data()))
		try #require(await phases[0].wait(for: .failure))
		try #require(await phases[1].wait(for: .failure))
		try #require(await phases[2].wait(for: .success))
		let loadedPhases = phases[2].recordedNames

		sut.screen.cache.retryFailedImages()

		try await waitForStart(of: [urls[0], urls[1]], in: loader)
		try loader.complete(urls[0], with: .success(TestImage.data()))
		try loader.complete(urls[1], with: .success(TestImage.data()))
		#expect(await phases[0].wait(for: .success))
		#expect(await phases[1].wait(for: .success))
		#expect(loader.requestedURLs.count == 5)
		#expect(phases[2].recordedNames == loadedPhases)
	}

	@Test
	func `Two calls start one load, and a load that runs does not start again`() async throws {
		let (sut, loader, phases) = makeSUT()
		try await waitForStart(of: urls, in: loader)
		loader.complete(urls[0], with: .failure(AnyError()))
		try #require(await phases[0].wait(for: .failure))

		sut.screen.cache.retryFailedImages()
		try await waitForStart(of: [urls[0]], in: loader)
		sut.screen.cache.retryFailedImages()
		sut.view.layOut()

		for url in urls {
			try loader.complete(url, with: .success(TestImage.data()))
		}
		for recorder in phases {
			#expect(await recorder.wait(for: .success))
		}
		#expect(loader.requestedURLs.count == 4)
	}

	private func makeSUT(isCacheDisabled: Bool = false) -> (HostedScreen, ImageDataLoaderSpy, [PhaseRecorder]) {
		let loader = ImageDataLoaderSpy()
		let phases = urls.map { _ in PhaseRecorder() }
		let sut = HostedScreen(url: nil, loader: loader) { [urls] _ in
			ForEach(urls.indices, id: \.self) { index in
				RemoteImage(url: urls[index]) { phases[index].record($0) }
			}
			.imageCacheDisabled(isCacheDisabled)
		}
		return (sut, loader, phases)
	}

	private func waitForStart(of urls: [URL], in loader: ImageDataLoaderSpy) async throws {
		try #require(await loader.wait(forAll: urls.map { .started($0) }))
	}
}

private extension ImageDataLoaderSpy {
	/// The requests of several views can come in any order.
	func complete(_ url: URL, with result: Result<Data, any Error>) {
		guard let index = requestedURLs.lastIndex(of: url) else { return }
		switch result {
		case let .success(data): complete(at: index, with: data)
		case let .failure(error): complete(at: index, with: error)
		}
	}
}
#endif
