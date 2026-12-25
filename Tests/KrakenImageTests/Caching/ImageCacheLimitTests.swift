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
		let sut = ImageCache(diskCache: URLCache(memoryCapacity: 0, diskCapacity: 10_000_000)) { SystemImageMemoryCache(limit: 1_000_000) }

		#expect(sut.memoryLimit == 1_000_000)
		#expect(sut.diskLimit == 10_000_000)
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

		#expect(folder.cache.diskCapacity == 0)
		// Without a capacity, the cache does not read the files that it still has.
		folder.cache.diskCapacity = 10_000_000
		#expect(await folder.waitUntilRemoved(url))
	}

	@Test(arguments: [[5_000_000], [0, 5_000_000], [0, 8_000_000]])
	func `Says the disk limit that the system uses`(limits: [Int]) throws {
		let folder = DiskCacheFolder()
		let sut = ImageCache(diskCache: folder.cache)

		for limit in limits {
			sut.diskLimit = limit
		}

		#expect(sut.diskLimit == folder.cache.diskCapacity)
		#expect(try sut.diskLimit == max(#require(limits.last), 5 * 1024 * 1024))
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
