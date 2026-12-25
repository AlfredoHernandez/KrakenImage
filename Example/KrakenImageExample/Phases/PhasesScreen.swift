//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PhasesScreen: View {
	var body: some View {
		List {
			Section("Photo") {
				PhotoCard(url: Photo.canal.url(width: 1800, height: 1200), title: Photo.canal.title)
			}
			Section("Photo that does not exist") {
				PhotoCard(url: Photo.missing.url(width: 1800, height: 1200), title: Photo.missing.title)
			}
			Section("No URL") {
				PhotoCard(url: nil, title: "No photo")
			}
		}
		.navigationTitle("Phases")
	}
}

private struct PhotoCard: View {
	let url: URL?
	let title: String

	var body: some View {
		RemoteImage(url: url, targetSize: PhotoCardContent.size, label: Text(title)) { phase in
			PhotoCardContent(phase: phase)
		}
		.frame(maxWidth: .infinity)
	}
}

#if DEBUG
#Preview {
	NavigationStack { PhasesScreen() }
		.imageDataLoader(PreviewImageDataLoader())
}
#endif
