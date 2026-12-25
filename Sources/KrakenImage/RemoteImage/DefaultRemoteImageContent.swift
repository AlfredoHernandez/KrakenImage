//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

public struct DefaultRemoteImageContent: View {
	let phase: RemoteImagePhase
	let contentMode: ContentMode
	let label: Text?
	@Environment(\.accessibilityReduceMotion) private var reduceMotion

	public var body: some View {
		ZStack {
			switch phase {
			case .empty: placeholder(Color.clear).accessibilityHidden(true)
			case .loading: placeholder(spinner)
			case let .success(image): loaded(image)
			case let .failure(_, retry): retryButton(action: retry)
			}
		}
		.animation(reduceMotion ? nil : .default, value: isLoading)
	}

	private var isLoading: Bool {
		if case .loading = phase {
			true
		} else {
			false
		}
	}

	private var spinner: some View {
		ViewThatFits {
			ProgressView().controlSize(.small)
			ProgressView().controlSize(.mini)
			Color.clear
		}
		.accessibilityElement()
		.accessibilityLabel(Text("Loading image", bundle: .module))
	}

	private func retryButton(action: @escaping @MainActor () -> Void) -> some View {
		Button(action: action) {
			placeholder(retryLabel).contentShape(.rect)
		}
		.buttonStyle(.plain)
		.accessibilityLabel(failureDescription)
		.accessibilityInputLabels([retryTitle])
	}

	private var retryTitle: Text {
		Text("Try again", bundle: .module)
	}

	private var failureDescription: Text {
		guard let label else { return Text("Image not loaded, try again", bundle: .module) }
		return Text("\(label): image not loaded, try again", bundle: .module)
	}

	private var retryLabel: some View {
		ViewThatFits {
			// Not a Label, because a List tints its icon and makes it wider.
			HStack { retryIconAndTitle }
				.padding(8)
			VStack { retryIconAndTitle }
				.padding(8)
			retryIcon
			retryIcon.resizable().scaledToFit()
		}
	}

	@ViewBuilder
	private var retryIconAndTitle: some View {
		retryIcon
		retryTitle
	}

	private var retryIcon: Image {
		Image(systemName: "arrow.clockwise")
	}

	private func placeholder(_ content: some View) -> some View {
		content
			.frame(maxWidth: .infinity, maxHeight: .infinity)
			.background(.quaternary)
	}

	@ViewBuilder
	private func loaded(_ image: Image) -> some View {
		let image = image.resizable().aspectRatio(contentMode: contentMode)
		Group {
			switch contentMode {
			case .fit:
				image
			case .fill:
				image
					.frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
					.clipped()
					.contentShape(.rect)
			}
		}
		.accessibilityIgnoresInvertColors()
	}
}
