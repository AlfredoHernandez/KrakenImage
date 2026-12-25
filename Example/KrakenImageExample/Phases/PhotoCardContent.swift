//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PhotoCardContent: View {
	static let size = CGSize(width: 300, height: 200)

	let phase: RemoteImagePhase

	var body: some View {
		content
			.frame(width: Self.size.width)
			.frame(minHeight: Self.size.height)
			.background(.indigo.opacity(0.15))
			.clipShape(.rect(cornerRadius: 16))
	}

	@ViewBuilder
	private var content: some View {
		switch phase {
		case .empty:
			Text("No photo yet")
				.foregroundStyle(.secondary)

		case .loading:
			ProgressView("Loading photo…")

		case let .success(image):
			image.resizable().scaledToFit()

		case let .failure(_, retry):
			VStack(spacing: 12) {
				Text("This photo did not load")
				Button("Reload", action: retry)
					.buttonStyle(.borderedProminent)
			}
			.multilineTextAlignment(.center)
			.padding()
		}
	}
}

#if DEBUG
#Preview("Without a photo") {
	PhasesPreview()
}

#Preview("Large text") {
	PhasesPreview()
		.dynamicTypeSize(.accessibility5)
}

private struct PhasesPreview: View {
	var body: some View {
		ScrollView {
			PhotoCardContent(phase: .empty)
			PhotoCardContent(phase: .loading)
			PhotoCardContent(phase: .failure(ImageLoadingError.unexpectedStatusCode(404)) {})
		}
	}
}
#endif
