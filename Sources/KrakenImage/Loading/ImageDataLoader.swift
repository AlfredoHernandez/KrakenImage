//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

public protocol ImageDataLoader: Sendable {
	/// Throws `CancellationError` when the calling task is cancelled.
	func data(from url: URL) async throws -> Data
}
