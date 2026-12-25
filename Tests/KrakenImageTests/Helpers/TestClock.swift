//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import os
import Testing

final class TestClock: Clock {
	typealias Duration = Swift.Duration

	struct Instant: InstantProtocol {
		var offset = Duration.zero

		func advanced(by duration: Duration) -> Instant {
			Instant(offset: offset + duration)
		}

		func duration(to other: Instant) -> Duration {
			other.offset - offset
		}

		static func < (lhs: Instant, rhs: Instant) -> Bool {
			lhs.offset < rhs.offset
		}
	}

	private struct Sleeper {
		let deadline: Instant
		let continuation: CheckedContinuation<Void, any Error>
	}

	private struct State {
		var now = Instant()
		var sleepers = [UUID: Sleeper]()
		var cancelled = Set<UUID>()
	}

	let minimumResolution = Duration.zero
	private let state = OSAllocatedUnfairLock(initialState: State())
	private let deadlines: AsyncStream<Duration>
	private let deadlinesContinuation: AsyncStream<Duration>.Continuation

	init() {
		(deadlines, deadlinesContinuation) = AsyncStream.makeStream()
	}

	var now: Instant {
		state.withLock { $0.now }
	}

	func sleep(until deadline: Instant, tolerance _: Duration?) async throws {
		let id = UUID()
		try await withTaskCancellationHandler {
			try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
				add(Sleeper(deadline: deadline, continuation: continuation), id: id)
			}
		} onCancel: {
			cancel(id)
		}
	}

	private func add(_ sleeper: Sleeper, id: UUID) {
		state.withLock { state in
			if state.cancelled.remove(id) != nil {
				sleeper.continuation.resume(throwing: CancellationError())
			} else if sleeper.deadline <= state.now {
				sleeper.continuation.resume()
			} else {
				state.sleepers[id] = sleeper
				deadlinesContinuation.yield(sleeper.deadline.offset)
			}
		}
	}

	private func cancel(_ id: UUID) {
		state.withLock { state in
			if let sleeper = state.sleepers.removeValue(forKey: id) {
				sleeper.continuation.resume(throwing: CancellationError())
			} else {
				state.cancelled.insert(id)
			}
		}
	}

	/// The time when the next sleep that starts will end. Nil when the test's time limit cancels it.
	func nextDeadline() async -> Duration? {
		for await deadline in deadlines {
			return deadline
		}
		return nil
	}

	func advance(to offset: Duration) {
		state.withLock { state in
			state.now = Instant(offset: offset)
			for (id, sleeper) in state.sleepers where sleeper.deadline <= state.now {
				state.sleepers[id] = nil
				sleeper.continuation.resume()
			}
		}
	}

	func advanceToNextDeadline() async throws {
		let deadline = await nextDeadline()
		try advance(to: #require(deadline))
	}

	/// Returns false when the test's time limit cancels it.
	func waitUntilNobodySleeps() async -> Bool {
		while state.withLock({ !$0.sleepers.isEmpty }) {
			if Task.isCancelled {
				return false
			}
			await Task.yield()
		}
		return true
	}
}
