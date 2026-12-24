//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

/// Keeps the images that `RemoteImage` loads, so they show at once the next time: decoded in memory and, with the
/// default loader, also as downloaded on disk.
///
/// An image in memory does not follow the HTTP expiry: it shows until the system needs the memory, the app quits or
/// you call `removeAll()`. Images on disk follow it.
@MainActor
public final class ImageCache {
	public static let shared = ImageCache(memoryLimit: defaultMemoryLimit, diskCache: .images)

	private static let defaultMemoryLimit = Int(min(ProcessInfo.processInfo.physicalMemory / 16, 256 * 1024 * 1024))

	/// To clear the cache is to replace the store, so a load that is still running cannot fill the new one.
	private(set) var store: ImageStore
	private let memoryLimit: Int
	private let diskCache: URLCache?

	/// The limit is in bytes of the decoded images.
	init(memoryLimit: Int, diskCache: URLCache? = nil) {
		self.memoryLimit = memoryLimit
		self.diskCache = diskCache
		store = ImageStore(memoryLimit: memoryLimit, usesStoredResponses: true)
	}

	/// The images that already show stay. A loader with its own `URLSession` keeps the HTTP cache of that session.
	public func removeAll() {
		// URLCache deletes its responses some time after this call, so until then it could still serve them.
		store = ImageStore(memoryLimit: memoryLimit, usesStoredResponses: false)
		diskCache?.removeAllCachedResponses()
	}
}
