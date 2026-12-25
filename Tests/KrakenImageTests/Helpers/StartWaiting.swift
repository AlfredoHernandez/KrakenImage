//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

/// The task already waits when this returns, because it keeps the main actor until the operation suspends.
@MainActor
func startWaiting<Value: Sendable>(
	priority: TaskPriority? = nil,
	_ operation: @escaping @MainActor () async throws -> Value,
) async -> TestTask<Value> {
	let (start, continuation) = AsyncStream.makeStream(of: Void.self)
	let task = Task(priority: priority) {
		continuation.finish()
		return try await operation()
	}
	for await _ in start {}
	return TestTask(task)
}
