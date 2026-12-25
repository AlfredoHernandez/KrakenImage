//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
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
	let storedResponses: StoredResponses
	private let makeMemoryCache: @MainActor () -> any ImageMemoryCache

	init(diskCache: URLCache?, makeMemoryCache: @escaping @MainActor () -> any ImageMemoryCache) {
		storedResponses = StoredResponses(cache: diskCache)
		self.makeMemoryCache = makeMemoryCache
		store = ImageStore(images: makeMemoryCache(), storedResponses: storedResponses)
	}

	/// Loads an image where there is no view that waits for it, such as in the timeline of a widget. It shares the image
	/// and the download with each `RemoteImage` that has the same loader. The `imageDataLoader(_:)` of a view does not
	/// count here.
	///
	/// The image keeps only the pixels that it needs to cover the target size, which is in pixels and not in points. It
	/// can be larger, if the cache already has a larger one. Nil gives the full size, up to 50 million pixels.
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

	/// The images that already show stay. A loader with its own `URLSession` keeps the HTTP cache of that session.
	/// A download that you start yourself with `URLSessionImageDataLoader` can still store its response after this call.
	public func removeAll() {
		storedResponses.removeAll()
		store = ImageStore(images: makeMemoryCache(), storedResponses: storedResponses)
	}
}
