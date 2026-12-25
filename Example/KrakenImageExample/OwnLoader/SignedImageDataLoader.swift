//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import KrakenImage

struct SignedImageDataLoader: ImageDataLoader {
	private let loader = URLSessionImageDataLoader()

	func data(from url: URL) async throws -> Data {
		try await loader.data(from: url)
	}

	func cacheKey(for url: URL) -> URL {
		guard var components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
		components.percentEncodedQueryItems?.removeAll { $0.name == "signature" }
		return components.url ?? url
	}
}
