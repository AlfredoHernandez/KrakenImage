//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PhotoCardContent: View {
	static let size = CGSize(width: 300, height: 200)

	let phase: RemoteImagePhase

	var body: some View {
		ZStack {
			// Keeps the shape of the photo, but lets large text make the card taller.
			Color.clear.aspectRatio(Self.size, contentMode: .fit)
			content
		}
		.multilineTextAlignment(.center)
		.frame(maxWidth: Self.size.width)
		.background(Color.card)
		.clipShape(.rect(cornerRadius: 16))
	}

	@ViewBuilder
	private var content: some View {
		switch phase {
		case .empty:
			Text("No photo yet")
				.foregroundStyle(Color.secondaryText)

		case .loading:
			ProgressView("Loading photo…")

		case let .success(image):
			image.resizable().scaledToFit()

		case let .failure(error, retry):
			VStack(spacing: 12) {
				Text(error.localizedDescription)
				Button("Reload", action: retry)
					.buttonStyle(.bordered)
			}
			.padding()

		@unknown default:
			EmptyView()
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
		.oceanTheme()
	}
}
#endif
