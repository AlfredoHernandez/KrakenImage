//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation

/// Keeps the images that `RemoteImage` loads, so they show at once the next time: decoded in memory and, with the
/// default loader, also as downloaded on disk.
///
/// An image in memory does not follow the HTTP expiry: it stays until the limit or the system asks for its memory, the
/// app quits or you remove it. Images on disk follow it, unless you set `diskLifetime`.
@MainActor
public final class ImageCache {
	public static let shared = ImageCache(diskCache: .images) { SystemImageMemoryCache(limit: defaultMemoryLimit) }

	private static let defaultMemoryLimit = Int(min(ProcessInfo.processInfo.physicalMemory / 16, 256 * 1024 * 1024))

	/// In bytes of the decoded images: one with 1000 x 1000 pixels takes about 4 MB. An animated one also counts its file.
	/// Zero keeps no image in memory.
	///
	/// By default, a sixteenth of the memory of the device, and never more than 256 MB. A minor version can change it.
	public var memoryLimit: Int {
		get { store.memoryLimit }
		set { store.memoryLimit = max(0, newValue) }
	}

	/// In bytes of the downloaded files. An image larger than 5% of the limit is not stored. Zero removes the files and
	/// stores no more. Any other limit under 5 MiB (5,242,880 bytes) becomes 5 MiB, the smallest one of the system.
	///
	/// By default, 200 MB. A minor version can change it. The app does not remember yours, so set it each time that the
	/// app starts, before the first image loads. If the files take more than a new limit, the system can remove all of them
	/// when it stores the next one.
	public var diskLimit: Int {
		get { storedResponses.limit }
		set { storedResponses.limit = max(0, newValue) }
	}

	/// How long an image on disk shows without a request, also with no connection. An older one asks the server if it
	/// changed, so it fails without a connection.
	///
	/// Nil, the default, follows the HTTP cache headers of each image. A lifetime replaces them, so it also keeps the images
	/// that the server asks not to store. It counts from the last answer of the server. A loader with its own `URLSession`
	/// ignores it.
	///
	/// The app does not remember it, so set it each time that the app starts, before the first image loads. An image that
	/// was already on disk without a lifetime asks the server once more.
	public var diskLifetime: Duration? {
		get { storedResponses.lifetime }
		set { storedResponses.lifetime = newValue }
	}

	/// To clear the cache is to replace the store, so a load that is still running cannot fill the new one.
	private(set) var store: ImageStore
	let storedResponses: StoredResponses
	let failedImageRetries = FailedImageRetries()
	private let makeMemoryCache: @MainActor () -> any ImageMemoryCache

	init(
		diskCache: URLCache?,
		now: @escaping @Sendable () -> Date = { .now },
		makeMemoryCache: @escaping @MainActor () -> any ImageMemoryCache,
	) {
		storedResponses = StoredResponses(cache: diskCache, now: now)
		self.makeMemoryCache = makeMemoryCache
		store = ImageStore(images: makeMemoryCache(), storedResponses: storedResponses)
	}

	/// Shares the image and the download with each `RemoteImage` that has the same loader. The `imageDataLoader(_:)` of a
	/// view does not count here.
	///
	/// The image keeps only the pixels that it needs to cover the target size, which is in pixels and not in points. It
	/// can be larger, if the cache already has a larger one. Nil, or a side that is not positive and finite, gives the
	/// full size. An animated image gives its first frame.
	///
	/// - Throws: `ImageLoadingError`, `CancellationError` when the calling task is cancelled, or what your loader throws.
	public func image(
		from url: URL,
		targetPixelSize: CGSize? = nil,
		loader: some ImageDataLoader = URLSessionImageDataLoader(),
	) async throws -> CGImage {
		let targetSize = targetPixelSize.flatMap { PixelSize(points: $0, scale: 1) }
		return try await ImagePipeline(loader: loader, cache: self).image(for: ImageRequest(url: url, targetSize: targetSize)).cgImage
	}

	/// Makes every `RemoteImage` on screen that shows a failure load again, such as for one button that reloads a whole
	/// list. The images that loaded, or load now, do not change. A failed one that is not on screen can load now or when it
	/// appears again.
	///
	/// It also counts for the views inside `imageCacheDisabled(_:)` and for the ones with a loader of your own. It does not
	/// repeat a `prefetchImages(_:targetSize:)` nor an `image(from:targetPixelSize:loader:)` that failed.
	public func retryFailedImages() {
		failedImageRetries.request()
	}

	/// Removes one image, such as a photo that changed under the same URL, so the next load asks the server for it.
	///
	/// A view that already shows the image keeps it, until it needs a larger one or gets a new identity. From the memory,
	/// it removes only the image of this loader.
	///
	/// If the server redirects the URL, or your loader asks for another one or has its own `URLSession`, the old file stays
	/// on disk until the next load. It can show again if the app quits before. The files of other URLs with the same
	/// `cacheKey(for:)` also stay, and the image shows again if one of them loads.
	public func removeImage(for url: URL, loader: some ImageDataLoader = URLSessionImageDataLoader()) {
		store.removeImage(for: ImageKey(loader: loader, request: ImageRequest(url: url, targetSize: nil)))
	}

	/// The images that already show stay. A loader with its own `URLSession` keeps the HTTP cache of that session.
	/// A download that you start yourself with `URLSessionImageDataLoader` can still store its response after this call.
	public func removeAll() {
		let memoryLimit = memoryLimit
		storedResponses.removeAll()
		store = ImageStore(images: makeMemoryCache(), storedResponses: storedResponses)
		self.memoryLimit = memoryLimit
	}
}
