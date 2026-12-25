//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

/// Callers that ask for the same key at the same time wait for one operation, which is cancelled when all of them are.
@MainActor
final class SharedTasks<Key: Hashable & Sendable, Value: Sendable> {
	@MainActor
	final class SharedTask {
		let key: Key
		fileprivate(set) var task: Task<Void, Never>?
		fileprivate(set) var waiters = [UUID: CheckedContinuation<Value, any Error>]()

		init(key: Key) {
			self.key = key
		}
	}

	private(set) var running = [Key: SharedTask]()

	/// Throws `CancellationError` as soon as the calling task is cancelled.
	func value(for key: Key, operation: @escaping @MainActor () async throws -> Value) async throws -> Value {
		try Task.checkCancellation()
		let shared = running[key].map(join) ?? start(operation, for: key)
		let waiterID = UUID()
		return try await withTaskCancellationHandler {
			try await withCheckedThrowingContinuation { shared.waiters[waiterID] = $0 }
		} onCancel: {
			Task { @MainActor in self.cancelWaiter(waiterID, of: shared) }
		}
	}

	/// The operations go on for the callers that already wait, and the next caller starts a new one.
	func stopSharing(where matches: (Key) -> Bool) {
		running = running.filter { !matches($0.key) }
	}

	/// Raises the priority of the operation to the one of the new caller. Swift does it only for a task that is awaited,
	/// not for one that resumes a continuation, so what the operation itself shares keeps its priority.
	private func join(_ shared: SharedTask) -> SharedTask {
		Task { await shared.task?.value }
		return shared
	}

	private func start(_ operation: @escaping @MainActor () async throws -> Value, for key: Key) -> SharedTask {
		let shared = SharedTask(key: key)
		running[key] = shared
		shared.task = Task {
			do {
				let value = try await operation()
				finish(shared, with: .success(value))
			} catch {
				finish(shared, with: .failure(error))
			}
		}
		return shared
	}

	private func finish(_ shared: SharedTask, with result: Result<Value, any Error>) {
		stopSharing(shared)
		for waiter in shared.waiters.values {
			waiter.resume(with: result)
		}
		shared.waiters.removeAll()
	}

	private func cancelWaiter(_ id: UUID, of shared: SharedTask) {
		guard let waiter = shared.waiters.removeValue(forKey: id) else { return }
		waiter.resume(throwing: CancellationError())
		// SwiftUI cancels a view's task just before it starts the next one. A new job lets that one join first.
		Task { cancelIfUnused(shared) }
	}

	private func cancelIfUnused(_ shared: SharedTask) {
		guard shared.waiters.isEmpty else { return }
		stopSharing(shared)
		shared.task?.cancel()
	}

	private func stopSharing(_ shared: SharedTask) {
		guard running[shared.key] === shared else { return }
		running[shared.key] = nil
	}
}
