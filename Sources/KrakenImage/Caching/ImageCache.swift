//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

/// Keeps the images that `RemoteImage` loads, so they show at once the next time: decoded in memory and, with the
/// default loader, also as downloaded on disk.
///
/// An image in memory does not follow the HTTP expiry: it stays until the limit or the system asks for its memory, the
/// app quits or you call `removeAll()`. Images on disk follow it.
@MainActor
public final class ImageCache {
	public static let shared = ImageCache(diskCache: .images) { SystemImageMemoryCache(limit: memoryLimit) }

	private static let memoryLimit = Int(min(ProcessInfo.processInfo.physicalMemory / 16, 256 * 1024 * 1024))

	/// To clear the cache is to replace the store, so a load that is still running cannot fill the new one.
	private(set) var store: ImageStore
	private let diskCache: URLCache?
	private let makeMemoryCache: @MainActor () -> any ImageMemoryCache

	init(diskCache: URLCache?, makeMemoryCache: @escaping @MainActor () -> any ImageMemoryCache) {
		self.diskCache = diskCache
		self.makeMemoryCache = makeMemoryCache
		store = ImageStore(images: makeMemoryCache(), usesStoredResponses: true)
	}

	/// The images that already show stay. A loader with its own `URLSession` keeps the HTTP cache of that session.
	public func removeAll() {
		// URLCache deletes its responses some time after this call, so until then it could still serve them.
		store = ImageStore(images: makeMemoryCache(), usesStoredResponses: false)
		diskCache?.removeAllCachedResponses()
	}
}
