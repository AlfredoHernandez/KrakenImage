//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Dispatch
import Network

protocol ConnectionMonitor: Sendable {
	/// Says if the device has a connection now, and then each time that it can have changed. The stream keeps the values
	/// that nobody has read yet.
	func connectionStatuses() -> AsyncStream<Bool>
}

/// On an Apple Watch, most apps never get a connected status: Apple's technote TN3135 says why.
struct SystemConnectionMonitor: ConnectionMonitor {
	private static let queue = DispatchQueue(label: "KrakenImage.SystemConnectionMonitor")

	func connectionStatuses() -> AsyncStream<Bool> {
		AsyncStream { continuation in
			let monitor = NWPathMonitor()
			monitor.pathUpdateHandler = { continuation.yield($0.status == .satisfied) }
			continuation.onTermination = { _ in monitor.cancel() }
			monitor.start(queue: Self.queue)
		}
	}
}
