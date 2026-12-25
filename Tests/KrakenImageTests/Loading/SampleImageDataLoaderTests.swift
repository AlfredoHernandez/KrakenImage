//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation
import KrakenImage
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct SampleImageDataLoaderTests {
	private let url = URL(filePath: "/any")

	@Test
	func `Gives an image of 600 x 400 pixels`() async throws {
		let image = try await ImageCache().image(from: url, loader: SampleImageDataLoader.image)

		#expect(image.width == 600)
		#expect(image.height == 400)
	}

	@Test
	func `Fails as without a connection`() async {
		await #expect(throws: ImageLoadingError.connectionFailed(.notConnectedToInternet)) {
			try await SampleImageDataLoader.failure.data(from: url)
		}
	}

	@Test
	func `Loads until the task is cancelled`() async throws {
		var hasEnded = false
		let load = await startWaiting { [url] in
			defer { hasEnded = true }
			return try await SampleImageDataLoader.loading.data(from: url)
		}

		_ = try await SampleImageDataLoader.image.data(from: url)
		#expect(!hasEnded)
		load.cancel()

		await #expect(throws: CancellationError.self) { try await load.value }
	}
}
