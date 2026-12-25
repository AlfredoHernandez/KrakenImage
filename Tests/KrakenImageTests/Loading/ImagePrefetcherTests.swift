//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImagePrefetcherTests {
	private let sut = ImagePrefetcher()
	private let loader = ImageDataLoaderSpy()

	@Test
	func `Loads the images into the cache, the first ones first and two at a time`() async throws {
		let pipeline = makePipeline()
		prefetch("a", "b", "c", "d", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])

		try loader.complete(at: 1, with: TestImage.data())
		try #require(await loader.wait(for: .started(url("c"))))

		#expect(pipeline.cachedImage(for: request("b")) != nil)
		#expect(await requestedNames() == ["a", "b", "c"])
	}

	@Test
	func `Starts nothing from a task that is already cancelled`() async throws {
		let pipeline = makePipeline()
		let start = TestTask(Task {
			withUnsafeCurrentTask { $0?.cancel() }
			prefetch("a", with: pipeline)
		})
		try await start.value

		#expect(await requestedNames().isEmpty)
	}

	@Test(arguments: [ImageLoadingError.emptyData, CancellationError()] as [any Error])
	func `A failure does not stop the other images`(error: any Error) async throws {
		let pipeline = makePipeline()
		prefetch("a", "b", "c", "d", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])

		loader.complete(at: 0, with: error)
		try #require(await loader.wait(for: .started(url("c"))))
		try loader.complete(at: 1, with: TestImage.data())
		try #require(await loader.wait(for: .started(url("d"))))

		#expect(pipeline.cachedImage(for: request("b")) != nil)
	}

	@Test
	func `Loads a repeated URL once`() async {
		prefetch("a", "a", "b", "a", "c", with: makePipeline())

		#expect(await requestedNames() == ["a", "b"])
	}

	@Test
	func `Does not download an image that is in memory`() async throws {
		let pipeline = makePipeline()
		let load = await startLoad("a", with: pipeline)
		try #require(await loader.wait(for: .started(url("a"))))
		try loader.complete(with: TestImage.data())
		_ = try await load.value

		prefetch("a", "b", "c", with: pipeline)

		try #require(await loader.wait(for: .started(url("c"))))
		#expect(await requestedNames() == ["a", "b", "c"])
	}

	@Test
	func `A new list keeps the loads that are still in it and cancels the others`() async throws {
		let pipeline = makePipeline()
		prefetch("a", "b", "c", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])

		prefetch("d", "e", "b", with: pipeline)

		try #require(await loader.wait(forAll: [.cancelled(url("a")), .started(url("d"))]))
		#expect(await requestedNames() == ["a", "b", "d"])
		try loader.complete(at: 1, with: TestImage.data())
		try #require(await loader.wait(for: .started(url("e"))))
		#expect(pipeline.cachedImage(for: request("b")) != nil)
	}

	@Test(arguments: [nil, ImageLoadingError.emptyData])
	func `Loads an image once while its URL stays in the list, also after a failure`(error: ImageLoadingError?) async throws {
		let pipeline = makePipeline(cache: ImageCache(diskCache: nil) { ForgetfulMemoryCache() })
		prefetch("a", "b", "c", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])
		if let error {
			loader.complete(at: 0, with: error)
		} else {
			try loader.complete(at: 0, with: TestImage.data())
		}
		try #require(await loader.wait(for: .started(url("c"))))

		prefetch("a", "c", "d", with: pipeline)
		#expect(await requestedNames() == ["a", "b", "c", "d"])

		prefetch("d", with: pipeline)
		prefetch("a", "d", with: pipeline)
		#expect(await requestedNames() == ["a", "b", "c", "d", "a"])
	}

	@Test
	func `Stops every load and starts no other`() async throws {
		prefetch("a", "b", "c", with: makePipeline())
		try #require(await requestedNames() == ["a", "b"])

		sut.stop()

		try #require(await loader.wait(forAll: [.cancelled(url("a")), .cancelled(url("b"))]))
		#expect(await requestedNames() == ["a", "b"])
	}

	@Test
	func `Stops a load that is twice in a list and in two lists`() async throws {
		let pipeline = makePipeline()
		prefetch("a", "a", with: pipeline)
		prefetch("a", with: pipeline)
		try #require(await requestedNames() == ["a"])

		sut.stop()

		#expect(await loader.wait(for: .cancelled(url("a"))))
	}

	@Test
	func `Tries a failed image again after a stop`() async throws {
		let pipeline = makePipeline()
		prefetch("a", "b", "c", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])
		loader.complete(with: ImageLoadingError.emptyData)
		try #require(await loader.wait(for: .started(url("c"))))

		sut.stop()
		prefetch("a", with: pipeline)

		#expect(await requestedNames() == ["a", "b", "c", "a"])
	}

	@Test
	func `Joins its own loads and keeps the limit when it starts again right after a stop`() async throws {
		let pipeline = makePipeline()
		prefetch("a", "b", "c", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])

		sut.stop()
		prefetch("a", "b", "c", with: pipeline)

		#expect(await requestedNames() == ["a", "b"])
	}

	@Test
	func `Shares its load with a view, for which it goes on after a stop`() async throws {
		let pipeline = makePipeline()
		prefetch("a", with: pipeline)
		try #require(await requestedNames() == ["a"])
		let load = await startLoad("a", with: pipeline)

		sut.stop()

		#expect(await requestedNames() == ["a"])
		try loader.complete(with: TestImage.data(width: 60))
		#expect(try await load.value == 60)
		loader.finishEvents()
		#expect(await !loader.wait(for: .cancelled(url("a"))))
	}

	@Test
	func `A load that runs while the cache is cleared does not fill it, and the next ones do`() async throws {
		let cache = ImageCache()
		let pipeline = makePipeline(cache: cache)
		prefetch("a", "b", "c", "d", with: pipeline)
		try #require(await requestedNames() == ["a", "b"])

		cache.removeAll()
		try loader.complete(at: 0, with: TestImage.data())
		try #require(await loader.wait(for: .started(url("c"))))
		try loader.complete(at: 2, with: TestImage.data())
		try #require(await loader.wait(for: .started(url("d"))))

		#expect(pipeline.cachedImage(for: request("a")) == nil)
		#expect(pipeline.cachedImage(for: request("c")) != nil)
	}

	@Test
	func `Loads with a low priority`() async {
		let recorder = PriorityRecorder()

		prefetch("a", with: ImagePipeline(loader: recorder, cache: ImageCache()))

		var priorities = recorder.priorities.makeAsyncIterator()
		let priority = await priorities.next()
		#expect(priority == .low)
	}

	private func makePipeline(cache: ImageCache = ImageCache()) -> ImagePipeline {
		ImagePipeline(loader: loader, cache: cache)
	}

	private func prefetch(_ names: String..., with pipeline: ImagePipeline) {
		sut.prefetch(names.map(request), with: pipeline)
	}

	private func startLoad(_ name: String, with pipeline: ImagePipeline) async -> TestTask<Int> {
		await startWaiting { try await pipeline.image(for: request(name)).width }
	}

	/// The main actor runs its jobs in order. So when a load that starts now makes its request, every load that had to
	/// start before it has made its own.
	private func requestedNames() async -> [String] {
		let lastLoader = ImageDataLoaderSpy()
		let last = await startLoad("last", with: ImagePipeline(loader: lastLoader, cache: ImageCache()))
		guard await lastLoader.wait(for: .started(url("last"))) else { return [] }
		lastLoader.complete(with: ImageLoadingError.emptyData)
		_ = try? await last.value
		return loader.requestedURLs.map(\.lastPathComponent)
	}

	private func request(_ name: String) -> ImageRequest {
		ImageRequest(url: url(name), targetSize: nil)
	}

	private func url(_ name: String) -> URL {
		URL(filePath: "/\(name)")
	}
}

private final class PriorityRecorder: ImageDataLoader {
	let priorities: AsyncStream<TaskPriority>
	private let continuation: AsyncStream<TaskPriority>.Continuation

	init() {
		(priorities, continuation) = AsyncStream.makeStream()
	}

	func data(from _: URL) async throws -> Data {
		continuation.yield(Task.currentPriority)
		return Data()
	}
}
