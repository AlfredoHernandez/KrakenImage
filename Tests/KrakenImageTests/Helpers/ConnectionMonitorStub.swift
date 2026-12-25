//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage

struct ConnectionMonitorStub: ConnectionMonitor {
	let statuses: [Bool]

	func connectionStatuses() -> AsyncStream<Bool> {
		AsyncStream { continuation in
			for status in statuses {
				continuation.yield(status)
			}
			continuation.finish()
		}
	}
}
