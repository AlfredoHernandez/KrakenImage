//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
	@Entry var connectionMonitor: any ConnectionMonitor = SystemConnectionMonitor()
}

/// Every view makes its requests with it, because one with another cache key loads the same image again.
@MainActor
struct ImageLoadingEnvironment: DynamicProperty {
	@Environment(\.imageDataLoader) private var loader
	@Environment(\.imageCache) private var cache
	@Environment(\.isImageCacheDisabled) private var isCacheDisabled
	@Environment(\.displayScale) var displayScale

	var pipeline: ImagePipeline {
		ImagePipeline(loader: loader, cache: isCacheDisabled ? nil : cache ?? .shared)
	}

	/// The target size is in points.
	func request(for url: URL, targetSize: CGSize?) -> ImageRequest {
		ImageRequest(url: url, targetSize: targetSize.flatMap { PixelSize(points: $0, scale: displayScale) })
	}

	/// The view size is in points.
	func request(for url: URL, viewSize: CGSize) -> ImageRequest {
		ImageRequest(url: url, targetSize: PixelSize(points: viewSize, scale: displayScale)?.roundedUpToStep)
	}
}
