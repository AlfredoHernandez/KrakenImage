//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Observation
import os
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RemoteImageModelTests {
	private let loader = ImageDataLoaderSpy()

	@Test
	func `Is empty and requests nothing without a URL`() async {
		let (sut, loader) = makeSUT()

		await sut.load(nil, with: loader)

		#expect(shownState(of: sut, for: nil) == .empty)
		#expect(loader.requestedURLs.isEmpty)
	}

	@Test
	func `Is loading for a URL before its load starts`() throws {
		let (sut, _) = makeSUT()

		#expect(try shownState(of: sut, for: anyURL()) == .loading)
	}

	@Test
	func `Is loading while the request is in flight`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)

		#expect(shownState(of: sut, for: url) == .loading)
		try loader.complete(with: imageData())
		try await load.value
	}

	@Test
	func `Does not notify observers when the first load starts`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let hasChanged = OSAllocatedUnfairLock(initialState: false)
		withObservationTracking {
			_ = sut.state(for: url, with: loader)
		} onChange: {
			hasChanged.withLock { $0 = true }
		}

		let load = try await startLoad(of: url, on: sut, with: loader)
		let hasChangedAtStart = hasChanged.withLock { $0 }
		try loader.complete(with: imageData())
		try await load.value
		let hasChangedAtEnd = hasChanged.withLock { $0 }

		#expect(!hasChangedAtStart)
		#expect(hasChangedAtEnd)
	}

	@Test
	func `Delivers the image when the load succeeds`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(with: imageData(width: 40))
		try await load.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Fails with the error of the loader`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: ImageLoadingError.unexpectedStatusCode(404))
		try await load.value

		#expect(shownState(of: sut, for: url) == .failed(.unexpectedStatusCode(404)))
	}

	@Test
	func `Fails with invalid image data when the data is not an image`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: Data("not-an-image".utf8))
		try await load.value

		#expect(shownState(of: sut, for: url) == .failed(.invalidImageData))
	}

	@Test
	func `Retry after a failure shows loading and asks for a new load`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		try await failLoad(of: url, on: sut, with: loader)
		let attempt = sut.attempt

		sut.retry()

		#expect(shownState(of: sut, for: url) == .loading)
		#expect(sut.attempt != attempt)
	}

	@Test
	func `Delivers the image when the load after a retry succeeds`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		try await failLoad(of: url, on: sut, with: loader)
		sut.retry()

		let load = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(at: 1, with: imageData(width: 40))
		try await load.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Retry does nothing after a success`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let load = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(with: imageData(width: 40))
		try await load.value
		let attempt = sut.attempt

		sut.retry()

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
		#expect(sut.attempt == attempt)
	}

	@Test
	func `Retry does not restart a load in flight`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let load = try await startLoad(of: url, on: sut, with: loader)
		let attempt = sut.attempt

		sut.retry()

		#expect(sut.attempt == attempt)
		try loader.complete(with: imageData())
		try await load.value
	}

	@Test
	func `Does not show the image of the old URL after the URL changes`() async throws {
		let (oldURL, newURL) = try (anyURL("old"), anyURL("new"))
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: oldURL, on: sut, with: loader)
		try loader.complete(with: imageData())
		try await load.value

		#expect(shownState(of: sut, for: newURL) == .loading)
		#expect(shownState(of: sut, for: nil) == .empty)
	}

	@Test
	func `A late image of the old URL does not replace the new image`() async throws {
		let (oldURL, newURL) = try (anyURL("old"), anyURL("new"))
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: oldURL, on: sut, with: loader)
		let newLoad = try await startLoad(of: newURL, on: sut, with: loader)
		try loader.complete(at: 1, with: imageData(width: 60))
		try await newLoad.value

		try loader.complete(at: 0, with: imageData(width: 40))
		try await oldLoad.value

		#expect(shownState(of: sut, for: newURL) == .loaded(width: 60))
	}

	@Test
	func `A late failure of the same URL does not replace the image of a newer load`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: url, on: sut, with: loader)
		let newLoad = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(at: 1, with: imageData(width: 60))
		try await newLoad.value

		loader.complete(at: 0, with: ImageLoadingError.emptyData)
		try await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 60))
	}

	@Test
	func `A late failure of the same URL does not end a newer load in flight`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: url, on: sut, with: loader)
		let newLoad = try await startLoad(of: url, on: sut, with: loader)

		loader.complete(at: 0, with: ImageLoadingError.emptyData)
		try await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loading)
		try loader.complete(at: 1, with: imageData(width: 60))
		try await newLoad.value
		#expect(shownState(of: sut, for: url) == .loaded(width: 60))
	}

	@Test
	func `A late image does not fill the state after the URL is removed and set again`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: url, on: sut, with: loader)
		await sut.load(nil, with: loader)

		try loader.complete(with: imageData())
		try await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loading)
	}

	@Test(arguments: [CancellationError(), ImageLoadingError.connectionFailed(.cancelled)] as [any Error])
	func `A cancelled load is not a failure`(error: any Error) async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let load = try await startLoad(of: url, on: sut, with: loader)

		load.cancel()
		loader.complete(with: error)
		try await load.value

		#expect(shownState(of: sut, for: url) == .loading)
	}

	@Test
	func `Fails when the loader throws cancellation on its own`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: CancellationError())
		try await load.value

		#expect(shownState(of: sut, for: url) == .failed(nil))
	}

	@Test
	func `Loads again when the view comes back after a cancelled load`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let cancelledLoad = try await startLoad(of: url, on: sut, with: loader)
		cancelledLoad.cancel()
		loader.complete(with: CancellationError())
		try await cancelledLoad.value

		let load = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(at: 1, with: imageData(width: 40))
		try await load.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Loads again when the view comes back after a failure`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		try await failLoad(of: url, on: sut, with: loader)

		let load = try await startLoad(of: url, on: sut, with: loader)

		#expect(shownState(of: sut, for: url) == .loading)
		try loader.complete(at: 1, with: imageData())
		try await load.value
	}

	@Test
	func `Keeps the image without a new load when the view comes back`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let firstLoad = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(with: imageData(width: 40))
		try await firstLoad.value

		try await sut.load(ImageRequest(url: url, targetSize: nil), with: ImageDataLoaderStub(data: imageData(width: 60)))

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Delivers an image that covers the target size`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		try await loadImage(width: 400, of: url, targetSize: .init(width: 100, height: 50), on: sut, with: loader)

		#expect(shownState(of: sut, for: url) == .loaded(width: 100))
	}

	@Test(arguments: [(targetSize: PixelSize(width: 200, height: 100), expectedWidth: 200), (targetSize: nil, expectedWidth: 400)])
	func `Keeps the image while it loads again for a bigger target size`(targetSize: PixelSize?, expectedWidth: Int) async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		try await loadImage(width: 400, of: url, targetSize: .init(width: 100, height: 50), on: sut, with: loader)

		let load = try await startLoad(of: url, targetSize: targetSize, on: sut, with: loader)

		#expect(shownState(of: sut, for: url) == .loaded(width: 100))
		try loader.complete(at: 1, with: imageData(width: 400, height: 200))
		try await load.value
		#expect(shownState(of: sut, for: url) == .loaded(width: expectedWidth))
	}

	@Test
	func `A bigger target size does not replace a very long image with a narrower one`() async throws {
		let url = try anyURL()
		let data = try imageData(width: 800, height: 15000)
		let (sut, loader) = makeSUT()
		let firstLoad = try await startLoad(of: url, targetSize: .init(width: 700, height: 100), on: sut, with: loader)
		loader.complete(with: data)
		try await firstLoad.value
		try #require(shownState(of: sut, for: url) == .loaded(width: 700))

		let load = try await startLoad(of: url, targetSize: .init(width: 900, height: 100), on: sut, with: loader)
		loader.complete(at: 1, with: data)
		try await load.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 800))
	}

	@Test
	func `Keeps the image without a new load when it covers the new target size`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		try await loadImage(width: 400, of: url, targetSize: .init(width: 100, height: 100), on: sut, with: loader)

		for targetSize in [PixelSize(width: 50, height: 50), PixelSize(width: 200, height: 100)] {
			try await sut.load(ImageRequest(url: url, targetSize: targetSize), with: ImageDataLoaderStub(data: imageData(width: 60)))

			#expect(shownState(of: sut, for: url) == .loaded(width: 200))
		}
	}

	@Test(arguments: [nil, PixelSize(width: 50, height: 50), PixelSize(width: 100, height: 100)])
	func `Keeps an image that is smaller than the target size without a new load`(firstTargetSize: PixelSize?) async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		try await loadImage(width: 40, of: url, targetSize: firstTargetSize, on: sut, with: loader)

		let request = ImageRequest(url: url, targetSize: .init(width: 100, height: 100))
		try await sut.load(request, with: ImageDataLoaderStub(data: imageData(width: 60)))

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Keeps the image when the load for a bigger target size fails, and loads again when the view comes back`() async throws {
		let url = try anyURL()
		let biggerSize = PixelSize(width: 200, height: 100)
		let (sut, loader) = makeSUT()
		try await loadImage(width: 400, of: url, targetSize: .init(width: 100, height: 50), on: sut, with: loader)

		let failedLoad = try await startLoad(of: url, targetSize: biggerSize, on: sut, with: loader)
		loader.complete(at: 1, with: ImageLoadingError.emptyData)
		try await failedLoad.value
		#expect(shownState(of: sut, for: url) == .loaded(width: 100))

		let load = try await startLoad(of: url, targetSize: biggerSize, on: sut, with: loader)
		try loader.complete(at: 2, with: imageData(width: 400, height: 200))
		try await load.value
		#expect(shownState(of: sut, for: url) == .loaded(width: 200))
	}

	@Test
	func `Drops the image when the URL and the target size change`() async throws {
		let (oldURL, newURL) = try (anyURL("old"), anyURL("new"))
		let (sut, loader) = makeSUT()
		try await loadImage(width: 400, of: oldURL, targetSize: .init(width: 100, height: 50), on: sut, with: loader)

		let load = try await startLoad(of: newURL, targetSize: .init(width: 50, height: 25), on: sut, with: loader)

		#expect(shownState(of: sut, for: newURL) == .loading)
		#expect(shownState(of: sut, for: oldURL) == .loading)
		loader.complete(at: 1, with: ImageLoadingError.emptyData)
		try await load.value
		#expect(shownState(of: sut, for: newURL) == .failed(.emptyData))
	}

	@Test
	func `A late image for an old target size does not replace the image`() async throws {
		let url = try anyURL()
		let (smallSize, bigSize) = (PixelSize(width: 100, height: 50), PixelSize(width: 200, height: 100))
		let (sut, loader) = makeSUT()
		try await loadImage(width: 400, of: url, targetSize: smallSize, on: sut, with: loader)
		let oldLoad = try await startLoad(of: url, targetSize: bigSize, on: sut, with: loader)
		try await sut.load(ImageRequest(url: url, targetSize: smallSize), with: ImageDataLoaderStub(data: imageData(width: 60)))

		try loader.complete(at: 1, with: imageData(width: 400, height: 200))
		try await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 100))
	}

	private enum ShownState: Equatable {
		case empty
		case loading
		case loaded(width: Int)
		/// Nil when the error is not an `ImageLoadingError`.
		case failed(ImageLoadingError?)
	}

	private func makeSUT() -> (sut: RemoteImageModel, loader: ImageDataLoaderSpy) {
		(RemoteImageModel(), loader)
	}

	private func loadImage(
		width: Int,
		of url: URL,
		targetSize: PixelSize?,
		on sut: RemoteImageModel,
		with loader: ImageDataLoaderSpy,
	) async throws {
		let load = try await startLoad(of: url, targetSize: targetSize, on: sut, with: loader)
		try loader.complete(with: imageData(width: width, height: width / 2))
		try await load.value
	}

	private func startLoad(
		of url: URL,
		targetSize: PixelSize? = nil,
		on sut: RemoteImageModel,
		with loader: ImageDataLoaderSpy,
	) async throws -> TestTask<Void> {
		let earlierRequests = loader.requestedURLs.count
		let load = await startWaiting {
			await sut.load(ImageRequest(url: url, targetSize: targetSize), with: loader)
			if loader.requestedURLs.count == earlierRequests {
				loader.finishEvents()
			}
		}
		try #require(await loader.wait(for: .started(url)), "The load ended without a request")
		return load
	}

	private func failLoad(of url: URL, on sut: RemoteImageModel, with loader: ImageDataLoaderSpy) async throws {
		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: ImageLoadingError.emptyData)
		try await load.value
		try #require(shownState(of: sut, for: url) == .failed(.emptyData))
	}

	private func shownState(of sut: RemoteImageModel, for url: URL?) -> ShownState {
		switch sut.state(for: url, with: loader) {
		case .empty: .empty
		case .loading: .loading
		case let .loaded(image): .loaded(width: image.width)
		case let .failed(error): .failed(error as? ImageLoadingError)
		}
	}

	private func anyURL(_ name: String = "any") throws -> URL {
		try #require(URL(string: "https://example.com/\(name).png"))
	}

	private func imageData(width: Int = 40, height: Int = 20) throws -> Data {
		try TestImage.data(width: width, height: height)
	}
}

/// Without a cache, every load makes its own request, so a test can choose the order in which they end.
private extension RemoteImageModel {
	func state(for url: URL?, with loader: any ImageDataLoader) -> State {
		state(for: url.map { ImageRequest(url: $0, targetSize: nil) }, in: ImagePipeline(loader: loader, cache: nil))
	}

	func load(_ request: ImageRequest?, with loader: any ImageDataLoader) async {
		await load(request, with: ImagePipeline(loader: loader, cache: nil))
	}
}
