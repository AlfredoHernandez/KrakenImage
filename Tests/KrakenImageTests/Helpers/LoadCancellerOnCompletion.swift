//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import os

/// Cancels the load after its response completes and before `URLSession` returns it to the loader.
final class LoadCancellerOnCompletion: NSObject, URLSessionTaskDelegate {
	private let load = OSAllocatedUnfairLock<Task<Data, any Error>?>(initialState: nil)

	/// Creates the task under the lock, so a fast response waits for it to be stored.
	func start(_ operation: @escaping @Sendable () async throws -> Data) -> TestTask<Data> {
		load.withLock { load in
			let task = Task { try await operation() }
			load = task
			return TestTask(task)
		}
	}

	func urlSession(_: URLSession, task _: URLSessionTask, didFinishCollecting _: URLSessionTaskMetrics) {
		load.withLock { $0?.cancel() }
	}
}
