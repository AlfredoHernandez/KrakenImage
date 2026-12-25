//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct ImageSizeScreen: View {
	@Environment(\.displayScale) private var displayScale
	@State private var viewSize = CGSize.zero
	private let photo = Photo.mountains
	private let photoSize = CGSize(width: 3000, height: 2000)

	var body: some View {
		LessonPage(lesson: .imageSize, code: Self.code) {
			LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 16)], spacing: 16) {
				MemoryCard(title: "Size of the view", memory: "At least " + memory(for: viewSize, scale: displayScale)) {
					RemoteImage(url: url, label: Text(photo.title))
						.photoShape()
						.onGeometryChange(for: CGSize.self) { $0.size } action: { viewSize = $0 }
				}
				MemoryCard(title: "Every pixel", memory: "About " + memory(for: photoSize)) {
					RemoteImage(url: url, targetSize: .zero, label: Text(photo.title))
						.photoShape()
						// The cache would also give this large image to the other view.
						.imageCacheDisabled()
				}
			}
			DemoNote(
				"They look the same, but the second one needs much more memory. The first one keeps some extra pixels, so a small change of size needs no new load.",
			)
		} controls: {
			EmptyView()
		}
	}

	private var url: URL? {
		photo.url(width: Int(photoSize.width), height: Int(photoSize.height))
	}

	private func memory(for size: CGSize, scale: CGFloat = 1) -> String {
		let bytesPerPixel = 4.0
		let bytes = size.width * scale * size.height * scale * bytesPerPixel
		return Int64(bytes).formatted(.byteCount(style: .memory))
	}

	private static let code = """
	// Keeps only the pixels that the view needs.
	RemoteImage(url: url)

	// Another size, in points.
	RemoteImage(
	    url: url,
	    targetSize: CGSize(width: 800, height: 600)
	)

	// Every pixel.
	RemoteImage(url: url, targetSize: .zero)
	"""
}

private struct MemoryCard<Photo: View>: View {
	let title: String
	let memory: String
	@ViewBuilder let photo: Photo

	var body: some View {
		VStack(spacing: 8) {
			photo
			Text(title)
				.font(.headline)
			Text(memory)
				.monospacedDigit()
				.foregroundStyle(.secondary)
		}
	}
}

#if DEBUG
#Preview {
	NavigationStack { ImageSizeScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
