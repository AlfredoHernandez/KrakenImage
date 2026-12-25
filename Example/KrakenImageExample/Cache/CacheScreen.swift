//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct CacheScreen: View {
	@State private var imageID = 0
	private let photo = Photo.canal

	var body: some View {
		LessonPage(lesson: .cache, code: Self.code) {
			RemoteImage(url: url, label: Text(photo.title))
				.photoShape()
				.id(imageID)
			DemoNote("Show it again, and there is no spinner. Remove it or clear everything, and it downloads again.")
		} controls: {
			Button("Show Again", action: showAgain)
				.glassButton()
			Button("Remove") {
				if let url {
					ImageCache.shared.removeImage(for: url)
				}
				showAgain()
			}
			.glassButton()
			Button("Clear All") {
				ImageCache.shared.removeAll()
				showAgain()
			}
			.glassButton()
		}
	}

	private var url: URL? {
		photo.url(width: 1200, height: 800)
	}

	/// An image on screen stays when it leaves the cache, so only a new view loads it again.
	private func showAgain() {
		imageID += 1
	}

	private static let code = """
	RemoteImage(url: url)
	    .id(imageID)

	// Removes one image. A new id makes the
	// view load it again.
	ImageCache.shared.removeImage(for: url)
	imageID += 1

	// Removes all of them.
	ImageCache.shared.removeAll()

	// Your own limits, in bytes. Set them when
	// the app starts.
	ImageCache.shared.memoryLimit = 100_000_000
	ImageCache.shared.diskLimit = 500_000_000

	// No cache for the images inside this view.
	ProfileView().imageCacheDisabled()
	"""
}

#if DEBUG
#Preview {
	NavigationStack { CacheScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
