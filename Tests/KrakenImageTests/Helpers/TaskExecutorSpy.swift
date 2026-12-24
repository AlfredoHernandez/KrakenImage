//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Dispatch
import os

/// Runs only the parts of a task that no actor isolates, so no jobs means that the work stayed on its actor.
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
final class TaskExecutorSpy: TaskExecutor {
	private let queue = DispatchQueue(label: "TaskExecutorSpy")
	private let jobs = OSAllocatedUnfairLock(initialState: 0)

	var jobCount: Int {
		jobs.withLock { $0 }
	}

	func enqueue(_ job: consuming ExecutorJob) {
		jobs.withLock { $0 += 1 }
		let job = UnownedJob(job)
		queue.async { job.runSynchronously(on: self.asUnownedTaskExecutor()) }
	}
}
