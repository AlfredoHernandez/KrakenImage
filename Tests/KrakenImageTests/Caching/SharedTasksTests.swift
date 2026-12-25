//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct SharedTasksTests {
	private let url = URL(filePath: "/any")

	@Test
	func `Two waiters with the same key share one operation`() async throws {
		let (sut, loader) = makeSUT()
		let waiters = try await startTwoWaiters(on: sut, loader: loader)

		loader.complete(with: Data("shared".utf8))

		for waiter in waiters {
			#expect(try await waiter.value == Data("shared".utf8))
		}
	}

	@Test
	func `Waiters with different keys do not share`() async throws {
		let (sut, loader) = makeSUT()
		let first = await startWaiter(for: "first", on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))
		let second = await startWaiter(for: "second", on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))

		loader.complete(at: 0, with: Data("first".utf8))
		loader.complete(at: 1, with: Data("second".utf8))

		#expect(try await first.value == Data("first".utf8))
		#expect(try await second.value == Data("second".utf8))
	}

	@Test
	func `A failure reaches every waiter, and the next one starts again`() async throws {
		let (sut, loader) = makeSUT()
		let waiters = try await startTwoWaiters(on: sut, loader: loader)

		loader.complete(with: ImageLoadingError.emptyData)

		for waiter in waiters {
			await #expect(throws: ImageLoadingError.emptyData) { try await waiter.value }
		}
		let next = await startWaiter(on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))
		loader.complete(at: 1, with: Data("next".utf8))
		#expect(try await next.value == Data("next".utf8))
	}

	@Test
	func `A cancelled waiter ends at once and does not disturb the other`() async throws {
		let (sut, loader) = makeSUT()
		let waiters = try await startTwoWaiters(on: sut, loader: loader)

		waiters[0].cancel()

		await #expect(throws: CancellationError.self) { try await waiters[0].value }
		loader.complete(with: Data("shared".utf8))
		#expect(try await waiters[1].value == Data("shared".utf8))
		loader.finishEvents()
		#expect(await !loader.wait(for: .cancelled(url)))
	}

	@Test
	func `Cancels the operation when every waiter is cancelled, and a new waiter does not join it`() async throws {
		let (sut, loader) = makeSUT()
		let waiters = try await startTwoWaiters(on: sut, loader: loader)

		for waiter in waiters {
			waiter.cancel()
			await #expect(throws: CancellationError.self) { try await waiter.value }
		}

		try #require(await loader.wait(for: .cancelled(url)))
		let new = await startWaiter(on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))
		loader.complete(at: 0, with: Data("cancelled".utf8))
		loader.complete(at: 1, with: Data("new".utf8))
		#expect(try await new.value == Data("new".utf8))
	}

	@Test
	func `A late result of a cancelled operation does not end the new one`() async throws {
		let (sut, loader) = makeSUT()
		let old = await startWaiter(on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))
		old.cancel()
		try #require(await loader.wait(for: .cancelled(url)))
		let new = await startWaiter(on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))

		loader.complete(at: 0, with: Data("cancelled".utf8))
		await #expect(throws: CancellationError.self) { try await old.value }
		let joining = await startWaiter(on: sut, loader: loader)

		try #require(loader.requestedURLs.count == 2)
		loader.complete(at: 1, with: Data("new".utf8))
		#expect(try await new.value == Data("new".utf8))
		#expect(try await joining.value == Data("new".utf8))
	}

	@Test
	func `A waiter that arrives right after the last one is cancelled keeps the operation`() async throws {
		let (sut, loader) = makeSUT()
		let old = await startWaiter(on: sut, loader: loader)
		try #require(await loader.wait(for: .started(url)))

		old.cancel()
		let new = await startWaiter(on: sut, loader: loader)

		try #require(loader.requestedURLs.count == 1)
		await #expect(throws: CancellationError.self) { try await old.value }
		loader.complete(with: Data("shared".utf8))
		#expect(try await new.value == Data("shared".utf8))
		loader.finishEvents()
		#expect(await !loader.wait(for: .cancelled(url)))
	}

	@Test
	func `A waiter that is already cancelled starts nothing`() async {
		let (sut, loader) = makeSUT()

		let waiter = TestTask(Task {
			withUnsafeCurrentTask { $0?.cancel() }
			return try await sut.value(for: "any") {
				loader.finishEvents()
				return Data()
			}
		})

		await #expect(throws: CancellationError.self) { try await waiter.value }
	}

	@Test(arguments: [
		(first: .low, second: .high, expected: .high),
		(first: .high, second: .low, expected: .high),
	] as [(first: TaskPriority, second: TaskPriority, expected: TaskPriority)])
	func `The operation gets the highest priority of its waiters`(
		first: TaskPriority,
		second: TaskPriority,
		expected: TaskPriority,
	) async throws {
		let sut = SharedTasks<String, TaskPriority>()
		let loader = ImageDataLoaderSpy()
		var waiters = [TestTask<TaskPriority>]()
		for priority in [first, second] {
			await waiters.append(startWaiting(priority: priority) { [url] in
				try await sut.value(for: "any") {
					_ = try await loader.data(from: url)
					return Task.currentPriority
				}
			})
		}
		try #require(await loader.wait(for: .started(url)))
		try #require(loader.requestedURLs.count == 1)

		loader.complete(with: Data())

		for waiter in waiters {
			#expect(try await waiter.value == expected)
		}
	}

	private func makeSUT() -> (sut: SharedTasks<String, Data>, loader: ImageDataLoaderSpy) {
		(SharedTasks(), ImageDataLoaderSpy())
	}

	private func startTwoWaiters(on sut: SharedTasks<String, Data>, loader: ImageDataLoaderSpy) async throws -> [TestTask<Data>] {
		let waiters = await [startWaiter(on: sut, loader: loader), startWaiter(on: sut, loader: loader)]
		try #require(await loader.wait(for: .started(url)))
		try #require(loader.requestedURLs.count == 1)
		return waiters
	}

	private func startWaiter(
		for key: String = "any",
		on sut: SharedTasks<String, Data>,
		loader: ImageDataLoaderSpy,
	) async -> TestTask<Data> {
		await startWaiting { [url] in
			try await sut.value(for: key) { try await loader.data(from: url) }
		}
	}
}
