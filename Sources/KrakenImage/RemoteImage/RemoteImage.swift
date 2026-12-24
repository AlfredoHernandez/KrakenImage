//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

/// Loads the image when it appears, cancels the load when it disappears and starts again when the URL changes.
///
/// Give it a frame or an aspect ratio, because its size can change when the image arrives.
///
/// A target size, in points, saves memory with large images: the image keeps only the pixels that cover that size on
/// the display. If it needs more pixels later, it loads again and shows the old image until the new one arrives. A
/// target size with a side that is not positive and finite is ignored.
public struct RemoteImage<Content: View>: View {
	private struct LoadID: Equatable {
		let request: ImageRequest?
		let attempt: Int
	}

	private let url: URL?
	private let targetSize: CGSize?
	private let label: Text?
	private let content: (RemoteImagePhase) -> Content
	@State private var model = RemoteImageModel()
	@Environment(\.imageDataLoader) private var loader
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
		.task(id: LoadID(request: request, attempt: model.attempt)) {
			await model.load(request, with: loader)
		}
	}

	private var request: ImageRequest? {
		url.map { ImageRequest(url: $0, targetSize: targetPixelSize) }
	}

	private var targetPixelSize: PixelSize? {
		targetSize.flatMap { PixelSize(points: $0, scale: displayScale) }
	}

	private var phase: RemoteImagePhase {
		switch model.state(for: url) {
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
