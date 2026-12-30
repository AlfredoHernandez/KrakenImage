//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Observation

@MainActor
@Observable
final class FailedImageRetries {
	private(set) var count = 0

	func request() {
		count += 1
	}
}
