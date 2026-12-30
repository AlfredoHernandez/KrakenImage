//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import os

/// Like the one of the system, each stream starts with the status of that moment and knows nothing from before.
final class ConnectionMonitorFake: ConnectionMonitor {
	private struct State {
		var isConnected = true
		var streams = [AsyncStream<Bool>.Continuation]()
	}

	private let state = OSAllocatedUnfairLock(initialState: State())

	var streamCount: Int {
		state.withLock { $0.streams.count }
	}

	func connectionStatuses() -> AsyncStream<Bool> {
		let (stream, continuation) = AsyncStream.makeStream(of: Bool.self)
		state.withLock { state in
			continuation.yield(state.isConnected)
			state.streams.append(continuation)
		}
		return stream
	}

	func setConnected(_ isConnected: Bool) {
		state.withLock { state in
			state.isConnected = isConnected
			for stream in state.streams {
				stream.yield(isConnected)
			}
		}
	}
}
