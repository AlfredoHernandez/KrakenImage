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
		var continuation: CheckedContinuation<Output, any Error>?
	}

	private let limit: Int
	private let state = OSAllocatedUnfairLock(initialState: State())

	private init(limit: Int) {
		self.limit = limit
	}

	/// A download that passes the limit stops and gives its response without all the data, so check both with
	/// `isTooLarge(_:limit:)`.
	static func run(_ request: URLRequest, limit: Int, with session: URLSession) async throws -> Output {
		try Task.checkCancellation()
		let download = LimitedDownload(limit: limit)
		let task = session.dataTask(with: request)
		task.delegate = download
		return try await withTaskCancellationHandler {
			try await withCheckedThrowingContinuation { continuation in
				download.state.withLock { $0.continuation = continuation }
				task.resume()
			}
		} onCancel: {
			task.cancel()
		}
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
		let (continuation, result) = state.withLock { state in
			defer { state.continuation = nil }
			return (state.continuation, Self.result(of: state, error: error))
		}
		continuation?.resume(with: result)
	}

	private static func result(of state: State, error: (any Error)?) -> Result<Output, any Error> {
		if let error, !state.isStopped {
			return .failure(error)
		}
		guard let response = state.response else { return .failure(URLError(.badServerResponse)) }
		return .success((state.data, response))
	}
}
