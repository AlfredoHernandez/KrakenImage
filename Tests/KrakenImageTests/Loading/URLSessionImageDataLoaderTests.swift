//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import KrakenImage
import Testing

struct URLSessionImageDataLoaderTests {
	@Test(arguments: [200, 204, 299])
	func `Delivers data on a successful status code`(status: Int) async throws {
		let data = Data("image-\(status)".utf8)
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: status, data: data))
		let (sut, _) = makeSUT()

		let received = try await sut.data(from: url)

		#expect(received == data)
	}

	@Test(arguments: [199, 300, 304, 404, 500])
	func `Throws the status code on an unsuccessful status code`(status: Int) async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: status, data: anyData()))
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.unexpectedStatusCode(status)) {
			try await sut.data(from: url)
		}
	}

	@Test
	func `Throws the status code rather than empty data on an unsuccessful status code without a body`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 404, data: Data()))
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.unexpectedStatusCode(404)) {
			try await sut.data(from: url)
		}
	}

	@Test
	func `Throws empty data on a successful status code without a body`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: Data()))
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.emptyData) {
			try await sut.data(from: url)
		}
	}

	@Test(arguments: [URLError.Code.notConnectedToInternet, .timedOut])
	func `Throws the URL error code when the connection fails`(code: URLError.Code) async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .failure(URLError(code)))
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.connectionFailed(code)) {
			try await sut.data(from: url)
		}
	}

	@Test
	func `Throws an unknown code when the connection fails without a URL error`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .failure(AnyError()))
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.connectionFailed(.unknown)) {
			try await sut.data(from: url)
		}
	}

	@Test
	func `Delivers the data of a file URL`() async throws {
		let data = anyData()
		let url = temporaryFileURL()
		try data.write(to: url)
		defer { try? FileManager.default.removeItem(at: url) }
		let (sut, _) = makeSUT()

		let received = try await sut.data(from: url)

		#expect(received == data)
	}

	@Test
	func `Throws empty data on an empty file`() async throws {
		let url = temporaryFileURL()
		try Data().write(to: url)
		defer { try? FileManager.default.removeItem(at: url) }
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.emptyData) {
			try await sut.data(from: url)
		}
	}

	@Test
	func `Throws file does not exist on a missing file`() async {
		let url = temporaryFileURL()
		let (sut, _) = makeSUT()

		await #expect(throws: ImageLoadingError.connectionFailed(.fileDoesNotExist)) {
			try await sut.data(from: url)
		}
	}

	@Test(.timeLimit(.minutes(1)))
	func `Cancels the request and throws cancellation when the task is cancelled in flight`() async throws {
		let (url, events) = try URLProtocolStub.makeURL(responding: .pending)
		let (sut, _) = makeSUT()
		let load = makeLoad(of: url, with: sut)
		var requestEvents = events.makeAsyncIterator()
		let firstEvent = await requestEvents.next()
		try #require(firstEvent == .started, "The load ended without starting a request")

		load.cancel()

		await #expect(throws: CancellationError.self) {
			try await load.value
		}
		let secondEvent = await requestEvents.next()
		#expect(secondEvent == .stopped)
	}

	@Test
	func `Throws cancellation when the task is already cancelled`() async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: 200, data: anyData()))
		let (sut, _) = makeSUT()

		let load = Task {
			withUnsafeCurrentTask { $0?.cancel() }
			return try await sut.data(from: url)
		}

		await #expect(throws: CancellationError.self) {
			try await load.value
		}
	}

	@Test(arguments: [(404, "any-data"), (200, ""), (200, "any-data")])
	func `Throws cancellation when the task is cancelled after the response completes`(status: Int, body: String) async throws {
		let (url, _) = try URLProtocolStub.makeURL(responding: .http(status: status, data: Data(body.utf8)))
		let canceller = LoadCancellerOnCompletion()
		let (sut, _) = makeSUT(delegate: canceller)

		let load = canceller.start { try await sut.data(from: url) }

		await #expect(throws: CancellationError.self) {
			try await load.value
		}
		#expect(load.isCancelled)
	}

	@Test(.timeLimit(.minutes(1)))
	func `Throws a cancelled connection when the session is invalidated in flight`() async throws {
		let (url, events) = try URLProtocolStub.makeURL(responding: .pending)
		let (sut, session) = makeSUT()
		let load = makeLoad(of: url, with: sut)
		var requestEvents = events.makeAsyncIterator()
		let firstEvent = await requestEvents.next()
		try #require(firstEvent == .started, "The load ended without starting a request")

		session.invalidateAndCancel()

		await #expect(throws: ImageLoadingError.connectionFailed(.cancelled)) {
			try await load.value
		}
	}

	private func makeSUT(delegate: (any URLSessionDelegate)? = nil) -> (sut: URLSessionImageDataLoader, session: URLSession) {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [URLProtocolStub.self]
		let session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
		return (URLSessionImageDataLoader(session: session), session)
	}

	private func makeLoad(of url: URL, with sut: URLSessionImageDataLoader) -> Task<Data, any Error> {
		Task {
			defer { URLProtocolStub.finishEventsUnlessStarted(for: url) }
			return try await sut.data(from: url)
		}
	}

	private func temporaryFileURL() -> URL {
		FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
	}

	private func anyData() -> Data {
		Data("any-data".utf8)
	}

	private struct AnyError: Error {}
}
