//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PrefetchScreen: View {
	@State private var isPrefetching = true
	@State private var stripID = 0

	var body: some View {
		LessonPage(lesson: .prefetch, code: Self.code) {
			PhotoStrip(photos: Photo.samples, isPrefetching: isPrefetching)
				.id(stripID)
			DemoNote("Scroll the photos with prefetch on. Then turn it off, start over and compare.")
		} controls: {
			Toggle("Prefetch", isOn: $isPrefetching)
				.toggleStyle(.switch)
				.fixedSize()
				.padding(.horizontal, 16)
				.padding(.vertical, 8)
				.glassCapsule()
			Button("Start Over", action: startOver)
				.glassButton()
		}
	}

	private func startOver() {
		ImageCache.shared.removeAll()
		// The images that already show stay, so only a new strip loads them again.
		stripID += 1
	}

	private static let code = """
	LazyHStack {
	    ForEach(photos) { photo in
	        RemoteImage(
	            url: photo.url,
	            targetSize: size,
	            contentMode: .fill
	        )
	        .frame(width: 160, height: 160)
	        .onAppear { shownIDs.insert(photo.id) }
	        .onDisappear { shownIDs.remove(photo.id) }
	    }
	}
	// Use the same size as the images.
	.prefetchImages(nextURLs, targetSize: size)

	// The URLs after the last photo on screen.
	var nextURLs: [URL] {
	    guard let last = photos.lastIndex(where: {
	        shownIDs.contains($0.id)
	    }) else { return [] }
	    return photos[(last + 1)...]
	        .prefix(12)
	        .compactMap(\\.url)
	}
	"""
}

private struct PhotoStrip: View {
	let photos: [Photo]
	let isPrefetching: Bool
	@State private var shownIDs = Set<Photo.ID>()
	private let size = CGSize(width: 160, height: 160)

	var body: some View {
		ScrollView(.horizontal) {
			LazyHStack(spacing: 12) {
				ForEach(photos) { photo in
					RemoteImage(url: url(of: photo), targetSize: size, contentMode: .fill, label: Text(photo.title))
						.frame(width: size.width, height: size.height)
						.clipShape(.rect(cornerRadius: 12))
						.onAppear { shownIDs.insert(photo.id) }
						.onDisappear { shownIDs.remove(photo.id) }
				}
			}
			.prefetchImages(isPrefetching ? nextURLs : [], targetSize: size)
		}
		.frame(height: size.height + 16)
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
	NavigationStack { PrefetchScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
