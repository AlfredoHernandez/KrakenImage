//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

/// Loads the image when it appears, cancels the load when it disappears and starts again when the URL changes.
///
/// Give it a frame or an aspect ratio, because its size can change when the image arrives.
public struct RemoteImage<Content: View>: View {
	private struct LoadID: Equatable {
		let url: URL?
		let attempt: Int
	}

	private let url: URL?
	private let label: Text?
	private let content: (RemoteImagePhase) -> Content
	@State private var model = RemoteImageModel()
	@Environment(\.imageDataLoader) private var loader

	/// - Parameter label: The accessibility label of the image, which is decorative without it.
	public init(url: URL?, label: Text? = nil, @ViewBuilder content: @escaping (RemoteImagePhase) -> Content) {
		self.url = url
		self.label = label
		self.content = content
	}

	public var body: some View {
		// The task needs a container, because it does not start on content that is empty.
		ZStack {
			content(phase)
		}
		.task(id: LoadID(url: url, attempt: model.attempt)) {
			await model.load(url.map { ImageRequest(url: $0, targetSize: nil) }, with: loader)
		}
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
		guard let label else { return Image(decorative: image, scale: 1) }
		return Image(image, scale: 1, label: label)
	}
}

public extension RemoteImage where Content == DefaultRemoteImageContent {
	/// - Parameters:
	///   - contentMode: `.fit` shows the whole image. `.fill` covers the space of the view and cuts what does not fit.
	///   - label: The accessibility label of the image. The button to try again also says it.
	init(url: URL?, contentMode: ContentMode = .fit, label: Text? = nil) {
		self.init(url: url, label: label) { phase in
			DefaultRemoteImageContent(phase: phase, contentMode: contentMode, label: label)
		}
	}
}
