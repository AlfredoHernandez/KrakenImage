//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation

@MainActor
final class HTTPCachingRecorder: ImageDataLoader {
	var data: Data
	var error: (any Error)?
	private(set) var recorded = [HTTPCaching]()

	init(data: Data = Data()) {
		self.data = data
	}

	func data(from _: URL) async throws -> Data {
		recorded.append(HTTPCaching.current)
		if let error {
			throw error
		}
		return data
	}
}
