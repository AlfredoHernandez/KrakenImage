//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import KrakenImage

/// Each request waits until the test completes it. Cancelling the task does not end the request,
/// so a test can also deliver a result too late.
@MainActor
final class ImageDataLoaderSpy: ImageDataLoader {
	enum Event: Equatable {
		case started(URL)
		case cancelled(URL)
	}

	private(set) var requestedURLs = [URL]()
	private var requests = [CheckedContinuation<Data, any Error>]()
	private let events: AsyncStream<Event>
	private let eventsContinuation: AsyncStream<Event>.Continuation

	init() {
		(events, eventsContinuation) = AsyncStream.makeStream()
	}

	func data(from url: URL) async throws -> Data {
		requestedURLs.append(url)
		return try await withTaskCancellationHandler {
			try await withCheckedThrowingContinuation { continuation in
				requests.append(continuation)
				eventsContinuation.yield(.started(url))
			}
		} onCancel: {
			eventsContinuation.yield(.cancelled(url))
		}
	}

	func complete(at index: Int = 0, with data: Data) {
		requests[index].resume(returning: data)
	}

	func complete(at index: Int = 0, with error: any Error) {
		requests[index].resume(throwing: error)
	}

	/// Drops the events before the expected one. Returns false when the events finish without it.
	func wait(for expected: Event) async -> Bool {
		for await event in events where event == expected {
			return true
		}
		return false
	}

	/// Like `wait(for:)`, for events that can come in any order.
	func wait(forAll expected: [Event]) async -> Bool {
		var missing = expected
		for await event in events {
			missing.removeAll { $0 == event }
			if missing.isEmpty {
				return true
			}
		}
		return false
	}

	/// Lets a waiting test fail at once instead of waiting for a request that never starts.
	func finishEvents() {
		eventsContinuation.finish()
	}
}
