//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

/// Its value stops waiting when the time limit cancels the test. `Task.value` waits forever for a task that never ends.
struct TestTask<Value: Sendable>: Sendable {
	private struct WaitCancelled: Error {}

	private let task: Task<Value, any Error>

	init(_ task: Task<Value, any Error>) {
		self.task = task
	}

	var value: Value {
		get async throws {
			let (results, continuation) = AsyncStream.makeStream(of: Result<Value, any Error>.self)
			Task { await continuation.yield(task.result) }
			for await result in results {
				return try result.get()
			}
			throw WaitCancelled()
		}
	}

	var isCancelled: Bool {
		task.isCancelled
	}

	func cancel() {
		task.cancel()
	}
}
