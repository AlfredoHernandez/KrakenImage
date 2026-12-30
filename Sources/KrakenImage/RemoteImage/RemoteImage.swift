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
/// To save memory, the image keeps only the pixels that it needs to cover the target size, in points, on the display.
/// Without a target size, the built-in content uses the size of the view, and content of your own gets the full size.
/// Set a target size there for images that you do not control, because a huge one can use hundreds of megabytes.
///
/// - The size of the view does not count a `scaleEffect`. For an image that zooms, set the target size, or `.zero` for
///   every pixel.
/// - A side that is not positive and finite means full size, so `.zero` before layout loads the full image.
/// - A new target size during the first load keeps the download but decodes again, or does both again without a cache, so
///   do not change it at each step of a resize.
/// - If the image in memory or on the screen has too few pixels, it shows until a larger one arrives, and also if that
///   load fails: the content gets no `.failure`.
public struct RemoteImage<Content: View>: View {
	private struct LoadID: Equatable {
		let key: ImageKey?
		let attempt: Int
	}

	private enum Sizing: Equatable {
		case target(CGSize?)
		case sizeOfView
	}

	private let url: URL?
	private let sizing: Sizing
	private let label: Text?
	private let content: (RemoteImagePhase) -> Content
	@State private var model = RemoteImageModel()
	/// SwiftUI knows it before it shows the view, so a cached image still shows at once.
	@State private var viewSize: CGSize?
	private var environment = ImageLoadingEnvironment()
	@Environment(\.connectionMonitor) private var connectionMonitor
	@State private var animator = ImageAnimator()
	private var animationEnvironment = ImageAnimationEnvironment()

	/// - Parameters:
	///   - url: Nil loads nothing, and the phase is `.empty`.
	///   - targetSize: With it, the image that the content gets has the scale of the display. Without it, one point for
	///     each pixel of the whole image. Make it resizable, because it can be larger or smaller than the target size.
	///   - label: The accessibility label of the image, which is decorative without it.
	///   - content: Its first phase is already `.success` when `ImageCache` has the image in memory.
	public init(url: URL?, targetSize: CGSize? = nil, label: Text? = nil, @ViewBuilder content: @escaping (RemoteImagePhase) -> Content) {
		self.init(url: url, sizing: .target(targetSize), label: label, content: content)
	}

	private init(url: URL?, sizing: Sizing, label: Text?, content: @escaping (RemoteImagePhase) -> Content) {
		self.url = url
		self.sizing = sizing
		self.label = label
		self.content = content
	}

	public var body: some View {
		// The task needs a container, because it does not start on content that is empty.
		ZStack {
			content(phase)
		}
		.task(id: LoadID(key: request.map(pipeline.key), attempt: model.attempt)) {
			// Without the size of the view there is no request yet, and to load nil would remove the image that shows.
			guard url == nil || request != nil else { return }
			let connectionStatuses = model.needsLoad(request, in: pipeline) ? connectionMonitor.connectionStatuses() : nil
			await model.load(request, with: pipeline)
			if let connectionStatuses {
				await model.retryWhenConnectionReturns(connectionStatuses)
			}
		}
		.modifier(FailedImageRetry(retry: model.retry))
		.task(id: animatedImage.map(ObjectIdentifier.init)) {
			await animator.play(animatedImage, on: animationEnvironment.clock)
		}
		.onGeometryChange(for: CGSize?.self) { [isMeasuring] in isMeasuring ? $0.size : nil } action: { size in
			// A view that collapses keeps its last size, and with it its image.
			guard let size, size.width > 0, size.height > 0 else { return }
			viewSize = size
		}
	}

	/// The view of a failure can have another size. That size must not start a new load, which could fail again and
	/// repeat without end.
	private var isMeasuring: Bool {
		if case .failure = phase {
			return false
		}
		return sizing == .sizeOfView
	}

	private var pipeline: ImagePipeline {
		environment.pipeline
	}

	private var request: ImageRequest? {
		guard let url else { return nil }
		return switch sizing {
		case let .target(size): environment.request(for: url, targetSize: size)
		case .sizeOfView: viewSize.map { environment.request(for: url, viewSize: $0) }
		}
	}

	private var phase: RemoteImagePhase {
		switch model.state(for: request, in: pipeline) {
		case .empty: .empty
		case .loading: .loading
		case let .loaded(image): .success(labeled(image))
		case let .failed(error): .failure(error, retry: model.retry)
		}
	}

	private var animatedImage: DecodedImage? {
		guard
			animationEnvironment.isEnabled,
			case let .loaded(image) = model.state(for: request, in: pipeline),
			image.animation != nil
		else {
			return nil
		}
		return image
	}

	private func labeled(_ image: DecodedImage) -> Image {
		let scale = scale(of: image)
		let frame = animator.frame(of: image)
		guard let label else { return Image(decorative: frame, scale: scale) }
		return Image(frame, scale: scale, label: label)
	}

	/// Without a target size, one point for each pixel of the whole image, so a smaller one does not change the layout.
	private func scale(of image: DecodedImage) -> CGFloat {
		sizing == .sizeOfView || request?.targetSize == nil ? image.scale : environment.displayScale
	}
}

public extension RemoteImage where Content == DefaultRemoteImageContent {
	/// - Parameters:
	///   - url: Nil loads nothing and shows only the background of the spinner.
	///   - targetSize: The size in points at which the image shows. Nil uses the size of the view.
	///   - contentMode: `.fit` shows the whole image. `.fill` covers the space of the view and cuts what does not fit.
	///   - label: The accessibility label of the image. The button to try again also says it.
	init(url: URL?, targetSize: CGSize? = nil, contentMode: ContentMode = .fit, label: Text? = nil) {
		self.init(url: url, sizing: targetSize.map(Sizing.target) ?? .sizeOfView, label: label) { phase in
			DefaultRemoteImageContent(phase: phase, contentMode: contentMode, label: label)
		}
	}
}
