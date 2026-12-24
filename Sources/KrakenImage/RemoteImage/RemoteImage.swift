//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

/// Loads the image when it appears, cancels the load when it disappears and starts again when the URL changes.
public struct RemoteImage<Content: View>: View {
	private struct LoadID: Equatable {
		let url: URL?
		let attempt: Int
	}

	private let url: URL?
	private let content: (RemoteImagePhase) -> Content
	@State private var model = RemoteImageModel()
	@Environment(\.imageDataLoader) private var loader

	public init(url: URL?, @ViewBuilder content: @escaping (RemoteImagePhase) -> Content) {
		self.url = url
		self.content = content
	}

	public var body: some View {
		// The task needs a container, because it does not start on content that is empty.
		ZStack {
			content(phase)
		}
		.task(id: LoadID(url: url, attempt: model.attempt)) {
			await model.load(url, with: loader)
		}
	}

	private var phase: RemoteImagePhase {
		switch model.state(for: url) {
		case .empty: .empty
		case .loading: .loading
		case let .loaded(image): .success(Image(decorative: image, scale: 1))
		case let .failed(error): .failure(error, retry: model.retry)
		}
	}
}

public extension RemoteImage where Content == DefaultRemoteImageContent {
	/// - Parameters:
	///   - contentMode: `.fit` shows the whole image. `.fill` covers the space of the view and cuts what does not fit.
	///   - label: What the image shows, for accessibility. The image is decorative without it.
	init(url: URL?, contentMode: ContentMode = .fit, label: Text? = nil) {
		self.init(url: url) { phase in
			DefaultRemoteImageContent(phase: phase, contentMode: contentMode, label: label)
		}
	}
}
