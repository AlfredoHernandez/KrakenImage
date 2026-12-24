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
		await load.value
	}

	@Test
	func `Does not notify observers when the first load starts`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let hasChanged = OSAllocatedUnfairLock(initialState: false)
		withObservationTracking {
			_ = sut.state(for: url)
		} onChange: {
			hasChanged.withLock { $0 = true }
		}

		let load = try await startLoad(of: url, on: sut, with: loader)
		let hasChangedAtStart = hasChanged.withLock { $0 }
		try loader.complete(with: imageData())
		await load.value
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
		await load.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Fails with the error of the loader`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: ImageLoadingError.unexpectedStatusCode(404))
		await load.value

		#expect(shownState(of: sut, for: url) == .failed(.unexpectedStatusCode(404)))
	}

	@Test
	func `Fails with invalid image data when the data is not an image`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: Data("not-an-image".utf8))
		await load.value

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
		await load.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	@Test
	func `Retry does nothing after a success`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let load = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(with: imageData(width: 40))
		await load.value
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
		await load.value
	}

	@Test
	func `Does not show the image of the old URL after the URL changes`() async throws {
		let (oldURL, newURL) = try (anyURL("old"), anyURL("new"))
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: oldURL, on: sut, with: loader)
		try loader.complete(with: imageData())
		await load.value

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
		await newLoad.value

		try loader.complete(at: 0, with: imageData(width: 40))
		await oldLoad.value

		#expect(shownState(of: sut, for: newURL) == .loaded(width: 60))
	}

	@Test
	func `A late failure of the same URL does not replace the image of a newer load`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: url, on: sut, with: loader)
		let newLoad = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(at: 1, with: imageData(width: 60))
		await newLoad.value

		loader.complete(at: 0, with: ImageLoadingError.emptyData)
		await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loaded(width: 60))
	}

	@Test
	func `A late failure of the same URL does not end a newer load in flight`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: url, on: sut, with: loader)
		let newLoad = try await startLoad(of: url, on: sut, with: loader)

		loader.complete(at: 0, with: ImageLoadingError.emptyData)
		await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loading)
		try loader.complete(at: 1, with: imageData(width: 60))
		await newLoad.value
		#expect(shownState(of: sut, for: url) == .loaded(width: 60))
	}

	@Test
	func `A late image does not fill the state after the URL is removed and set again`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let oldLoad = try await startLoad(of: url, on: sut, with: loader)
		await sut.load(nil, with: loader)

		try loader.complete(with: imageData())
		await oldLoad.value

		#expect(shownState(of: sut, for: url) == .loading)
	}

	@Test(arguments: [CancellationError(), ImageLoadingError.connectionFailed(.cancelled)] as [any Error])
	func `A cancelled load is not a failure`(error: any Error) async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let load = try await startLoad(of: url, on: sut, with: loader)

		load.cancel()
		loader.complete(with: error)
		await load.value

		#expect(shownState(of: sut, for: url) == .loading)
	}

	@Test
	func `Fails when the loader throws cancellation on its own`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()

		let load = try await startLoad(of: url, on: sut, with: loader)
		loader.complete(with: CancellationError())
		await load.value

		#expect(shownState(of: sut, for: url) == .failed(nil))
	}

	@Test
	func `Loads again when the view comes back after a cancelled load`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let cancelledLoad = try await startLoad(of: url, on: sut, with: loader)
		cancelledLoad.cancel()
		loader.complete(with: CancellationError())
		await cancelledLoad.value

		let load = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(at: 1, with: imageData(width: 40))
		await load.value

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
		await load.value
	}

	@Test
	func `Keeps the image without a new load when the view comes back`() async throws {
		let url = try anyURL()
		let (sut, loader) = makeSUT()
		let firstLoad = try await startLoad(of: url, on: sut, with: loader)
		try loader.complete(with: imageData(width: 40))
		await firstLoad.value

		try await sut.load(url, with: ImageDataLoaderStub(data: imageData(width: 60)))

		#expect(shownState(of: sut, for: url) == .loaded(width: 40))
	}

	private enum ShownState: Equatable {
		case empty
		case loading
		case loaded(width: Int)
		/// Nil when the error is not an `ImageLoadingError`.
		case failed(ImageLoadingError?)
	}

	private func makeSUT() -> (sut: RemoteImageModel, loader: ImageDataLoaderSpy) {
		(RemoteImageModel(), ImageDataLoaderSpy())
	}

	private func startLoad(of url: URL, on sut: RemoteImageModel, with loader: ImageDataLoaderSpy) async throws -> Task<Void, Never> {
		let earlierRequests = loader.requestedURLs.count
		let load = Task {
			await sut.load(url, with: loader)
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
		await load.value
		try #require(shownState(of: sut, for: url) == .failed(.emptyData))
	}

	private func shownState(of sut: RemoteImageModel, for url: URL?) -> ShownState {
		switch sut.state(for: url) {
		case .empty: .empty
		case .loading: .loading
		case let .loaded(image): .loaded(width: image.width)
		case let .failed(error): .failed(error as? ImageLoadingError)
		}
	}

	private func anyURL(_ name: String = "any") throws -> URL {
		try #require(URL(string: "https://example.com/\(name).png"))
	}

	private func imageData(width: Int = 40) throws -> Data {
		try TestImage.data(width: width)
	}

	private struct ImageDataLoaderStub: ImageDataLoader {
		let data: Data

		func data(from _: URL) async throws -> Data {
			data
		}
	}
}
