//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PhotoGridScreen: View {
	@State private var gridID = 0

	var body: some View {
		ScrollView {
			Text("Leave this screen and come back: the photos show at once, without a spinner.")
				.font(.subheadline)
				.foregroundStyle(.secondary)
				.frame(maxWidth: .infinity, alignment: .leading)
			PhotoGrid(photos: Photo.samples)
				.id(gridID)
		}
		.contentMargins(.horizontal, 16, for: .scrollContent)
		.navigationTitle("Photo Grid")
		.toolbar {
			Button("Clear Cache", action: clearCache)
		}
	}

	private func clearCache() {
		ImageCache.shared.removeAll()
		// The images that already show stay, so only a new grid loads them again.
		gridID += 1
	}
}

private struct PhotoGrid: View {
	let photos: [Photo]
	@State private var shownIDs = Set<Photo.ID>()
	private let maximumSide = 160.0

	var body: some View {
		LazyVGrid(columns: [GridItem(.adaptive(minimum: 100, maximum: maximumSide), spacing: 8)], spacing: 8) {
			ForEach(photos) { photo in
				RemoteImage(url: url(of: photo), targetSize: targetSize, contentMode: .fill, label: Text(photo.title))
					.aspectRatio(1, contentMode: .fit)
					.clipShape(.rect(cornerRadius: 8))
					.onAppear { shownIDs.insert(photo.id) }
					.onDisappear { shownIDs.remove(photo.id) }
			}
		}
		.prefetchImages(nextURLs, targetSize: targetSize)
	}

	private var targetSize: CGSize {
		CGSize(width: maximumSide, height: maximumSide)
	}

	private var nextURLs: [URL] {
		guard let last = photos.lastIndex(where: { shownIDs.contains($0.id) }) else { return [] }
		return photos[(last + 1)...].prefix(12).compactMap(url)
	}

	private func url(of photo: Photo) -> URL? {
		photo.url(width: 800, height: 800)
	}
}

#if DEBUG
#Preview {
	NavigationStack { PhotoGridScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
