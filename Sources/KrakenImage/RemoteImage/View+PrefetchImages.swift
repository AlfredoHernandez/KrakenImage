//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

public extension View {
	/// Loads images into `ImageCache` before the `RemoteImage` that shows each one appears, a few at a time and the first
	/// ones first.
	///
	/// Set it on the container of those images, such as a grid or a list, inside the same `imageDataLoader(_:)`. Give it
	/// only the images that come next, because in memory they can take the place of others.
	///
	/// - When the URLs change, the loads of the ones that stay go on and the others stop. All of them stop when the view
	///   disappears. A load that a `RemoteImage` also waits for never stops.
	/// - An image that fails is not tried again while its URL stays in the list, but its `RemoteImage` tries when it
	///   appears.
	/// - It does nothing where `imageCacheDisabled(_:)` turns off the cache.
	///
	/// - Parameter targetSize: The same one as in the `RemoteImage`. If not, the image can load again when it appears.
	func prefetchImages(_ urls: [URL], targetSize: CGSize? = nil) -> some View {
		modifier(ImagePrefetching(urls: urls, targetSize: targetSize))
	}
}

private struct ImagePrefetching: ViewModifier {
	let urls: [URL]
	let targetSize: CGSize?
	@State private var prefetcher = ImagePrefetcher()
	private var environment = ImageLoadingEnvironment()

	init(urls: [URL], targetSize: CGSize?) {
		self.urls = urls
		self.targetSize = targetSize
	}

	func body(content: Content) -> some View {
		let pipeline = environment.pipeline
		let requests = pipeline.cache == nil ? [] : urls.map { environment.request(for: $0, targetSize: targetSize) }
		content
			.task(id: requests.map(pipeline.key)) {
				// The view can disappear before its task starts, and then nothing would stop the loads.
				guard !Task.isCancelled else { return }
				prefetcher.prefetch(requests, with: pipeline)
			}
			.onDisappear(perform: prefetcher.stop)
	}
}
