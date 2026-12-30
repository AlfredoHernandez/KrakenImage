//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import os

/// `URLSession.data(for:)` cannot stop at a limit, and `URLSession.bytes(for:)` gives the bytes one at a time.
final class LimitedDownload: NSObject, URLSessionDataDelegate {
	typealias Output = (data: Data, response: URLResponse)

	private struct State {
		var data = Data()
		var response: URLResponse?
		var isStopped = false
	}

	private let limit: Int
	private let output: AsyncThrowingStream<Output, any Error>.Continuation
	private let state = OSAllocatedUnfairLock(initialState: State())

	private init(limit: Int, output: AsyncThrowingStream<Output, any Error>.Continuation) {
		self.limit = limit
		self.output = output
	}

	/// A download that passes the limit stops and gives its response without all the data, so check both with
	/// `isTooLarge(_:limit:)`.
	static func run(_ request: URLRequest, limit: Int, with session: URLSession) async throws -> Output {
		try Task.checkCancellation()
		// A stream keeps a result that comes before anybody waits for it, such as when the task is cancelled at the start.
		let (outputs, continuation) = AsyncThrowingStream.makeStream(of: Output.self, throwing: (any Error).self)
		let task = session.dataTask(with: request)
		task.delegate = LimitedDownload(limit: limit, output: continuation)
		continuation.onTermination = { _ in task.cancel() }
		// The session of an app can cancel the task before it has its delegate, which then never gets the end.
		if task.state != .suspended {
			continuation.finish(throwing: URLError(.cancelled))
		}
		task.resume()
		for try await output in outputs {
			return output
		}
		throw CancellationError()
	}

	static func isTooLarge(_ output: Output, limit: Int) -> Bool {
		output.data.count > limit || output.response.expectedContentLength > Int64(limit)
	}

	func urlSession(_: URLSession, dataTask _: URLSessionDataTask, didReceive response: URLResponse) async -> URLSession.ResponseDisposition {
		state.withLock { state in
			state.response = response
			state.isStopped = Self.isTooLarge((state.data, response), limit: limit)
			return state.isStopped ? .cancel : .allow
		}
	}

	func urlSession(_: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
		let isStopped = state.withLock { state in
			state.data.append(data)
			state.isStopped = state.data.count > limit
			return state.isStopped
		}
		if isStopped {
			dataTask.cancel()
		}
	}

	func urlSession(_: URLSession, task _: URLSessionTask, didCompleteWithError error: (any Error)?) {
		output.yield(with: state.withLock { Self.result(of: $0, error: error) })
		output.finish()
	}

	private static func result(of state: State, error: (any Error)?) -> Result<Output, any Error> {
		if let error, !state.isStopped {
			return .failure(error)
		}
		guard let response = state.response else { return .failure(URLError(.badServerResponse)) }
		return .success((state.data, response))
	}
}
