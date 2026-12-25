//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

/// Loads the image when it appears, cancels the load when it disappears and starts again when the URL changes. An image
/// that `ImageCache` has in memory shows at once, without the loading phase. `.imageDataLoader(_:)` says what a new
/// loader does.
///
/// Give it a frame or an aspect ratio, because its size can change when the image arrives.
///
/// A target size, in points, saves memory: the image keeps only the pixels that cover that size on the display. Set it
/// for images that you do not control, because a huge one can use gigabytes at full size.
///
/// - A side that is not positive and finite means full size, so `.zero` before layout loads the full image.
/// - A new target size during the first load keeps the download but decodes again, or does both again without a cache, so
///   do not change it at each step of a resize.
/// - If the image needs more pixels later, it loads again. The old image stays until the new one arrives, and also if
///   that load fails: the content gets no `.failure`.
public struct RemoteImage<Content: View>: View {
	private struct LoadID: Equatable {
		let key: ImageKey?
		let attempt: Int
	}

	private let url: URL?
	private let targetSize: CGSize?
	private let label: Text?
	private let content: (RemoteImagePhase) -> Content
	@State private var model = RemoteImageModel()
	@Environment(\.imageDataLoader) private var loader
	@Environment(\.imageCache) private var cache
	@Environment(\.isImageCacheDisabled) private var isCacheDisabled
	@Environment(\.displayScale) private var displayScale

	/// - Parameters:
	///   - targetSize: With it, the image that the content gets has the scale of the display. Without it, one point for
	///     each pixel. Make that image resizable, because it can be larger or smaller than the target size.
	///   - label: The accessibility label of the image, which is decorative without it.
	public init(url: URL?, targetSize: CGSize? = nil, label: Text? = nil, @ViewBuilder content: @escaping (RemoteImagePhase) -> Content) {
		self.url = url
		self.targetSize = targetSize
		self.label = label
		self.content = content
	}

	public var body: some View {
		// The task needs a container, because it does not start on content that is empty.
		ZStack {
			content(phase)
		}
		.task(id: LoadID(key: request.map(pipeline.key), attempt: model.attempt)) {
			await model.load(request, with: pipeline)
		}
	}

	private var pipeline: ImagePipeline {
		ImagePipeline(loader: loader, cache: isCacheDisabled ? nil : cache ?? .shared)
	}

	private var request: ImageRequest? {
		url.map { ImageRequest(url: $0, targetSize: targetPixelSize) }
	}

	private var targetPixelSize: PixelSize? {
		targetSize.flatMap { PixelSize(points: $0, scale: displayScale) }
	}

	private var phase: RemoteImagePhase {
		switch model.state(for: request, in: pipeline) {
		case .empty: .empty
		case .loading: .loading
		case let .loaded(image): .success(labeled(image))
		case let .failed(error): .failure(error, retry: model.retry)
		}
	}

	private func labeled(_ image: CGImage) -> Image {
		let scale = targetPixelSize == nil ? 1 : displayScale
		guard let label else { return Image(decorative: image, scale: scale) }
		return Image(image, scale: scale, label: label)
	}
}

public extension RemoteImage where Content == DefaultRemoteImageContent {
	/// - Parameters:
	///   - contentMode: `.fit` shows the whole image. `.fill` covers the space of the view and cuts what does not fit.
	///   - label: The accessibility label of the image. The button to try again also says it.
	init(url: URL?, targetSize: CGSize? = nil, contentMode: ContentMode = .fit, label: Text? = nil) {
		self.init(url: url, targetSize: targetSize, label: label) { phase in
			DefaultRemoteImageContent(phase: phase, contentMode: contentMode, label: label)
		}
	}
}
