//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import CoreGraphics
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ImageCacheLimitTests {
	private let request = ImageRequest(url: URL(filePath: "/any"), targetSize: nil)

	@Test
	func `Drops the images in memory that a new limit has no room for, also after a clear`() async throws {
		let sut = ImageCache(diskCache: nil) { SystemImageMemoryCache(limit: 1_000_000) }
		let pipeline = try ImagePipeline(loader: ImageDataLoaderStub(data: TestImage.data()), cache: sut)
		_ = try await pipeline.image(for: request)

		sut.memoryLimit = 1
		#expect(pipeline.cachedImage(for: request) == nil)

		sut.removeAll()
		_ = try await pipeline.image(for: request)
		#expect(pipeline.cachedImage(for: request) == nil)
		#expect(sut.memoryLimit == 1)
	}

	@Test
	func `Starts with the limits of its parts`() {
		let sut = ImageCache(diskCache: URLCache(memoryCapacity: 0, diskCapacity: 3_000_000)) { SystemImageMemoryCache(limit: 1_000_000) }

		#expect(sut.memoryLimit == 1_000_000)
		#expect(sut.diskLimit == 3_000_000)
	}

	@Test
	func `Gives the disk a larger limit`() {
		let folder = DiskCacheFolder()
		let sut = ImageCache(diskCache: folder.cache)

		sut.diskLimit = 50_000_000

		#expect(folder.cache.diskCapacity == 50_000_000)
		#expect(sut.diskLimit == 50_000_000)
	}

	@Test
	func `Removes the files on disk with a limit of zero`() async throws {
		let folder = DiskCacheFolder()
		let sut = ImageCache(diskCache: folder.cache)
		let url = try #require(URL(string: "https://example.com/\(UUID().uuidString)"))
		try await folder.store(url)

		sut.diskLimit = 0

		#expect(await folder.waitUntilRemoved(url))
		#expect(folder.cache.diskCapacity == 0)
	}

	@Test
	func `A negative limit is zero`() {
		let folder = DiskCacheFolder()
		let sut = ImageCache(diskCache: folder.cache)

		sut.memoryLimit = -1
		sut.diskLimit = -1

		#expect(sut.memoryLimit == 0)
		#expect(sut.diskLimit == 0)
		#expect(folder.cache.diskCapacity == 0)
	}
}
