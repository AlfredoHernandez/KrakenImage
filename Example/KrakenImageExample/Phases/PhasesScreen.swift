//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PhasesScreen: View {
	var body: some View {
		List {
			Section("Photo") {
				PhotoCard(photo: .canal)
			}
			Section("Photo that does not exist") {
				PhotoCard(photo: .missing)
			}
			Section("No URL") {
				PhotoCard(photo: nil)
			}
		}
		.navigationTitle("Phases")
	}
}

private struct PhotoCard: View {
	let photo: Photo?

	var body: some View {
		RemoteImage(
			url: photo?.url(width: 1800, height: 1200),
			targetSize: PhotoCardContent.size,
			label: photo.map { Text($0.title) },
		) { phase in
			PhotoCardContent(phase: phase)
		}
		.frame(maxWidth: .infinity)
	}
}

#if DEBUG
#Preview {
	NavigationStack { PhasesScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
