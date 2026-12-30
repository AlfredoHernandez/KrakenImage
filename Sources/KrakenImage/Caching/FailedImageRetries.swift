//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Observation

/// The views observe the count, so the cache does not need to know them.
@MainActor
@Observable
final class FailedImageRetries {
	private(set) var count = 0

	func request() {
		count += 1
	}
}
