//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import KrakenImage

actor FirstRequestFailsLoader: ImageDataLoader {
	private let loader = URLSessionImageDataLoader()
	private var isFirstRequest = true

	func data(from url: URL) async throws -> Data {
		if isFirstRequest, let missingURL = Photo.missing.url(width: 1800, height: 1200) {
			isFirstRequest = false
			return try await loader.data(from: missingURL)
		}
		return try await loader.data(from: url)
	}
}
