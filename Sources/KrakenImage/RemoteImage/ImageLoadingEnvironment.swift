//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

/// The only way to make requests from a view, so an image that one view loads is in the cache for the others.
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
}
