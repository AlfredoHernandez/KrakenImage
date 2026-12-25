//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct TargetSizeScreen: View {
	@Environment(\.displayScale) private var displayScale
	private let photo = Photo.mountains
	private let photoSize = CGSize(width: 3000, height: 2000)
	private let viewSize = CGSize(width: 300, height: 200)

	var body: some View {
		List {
			Section {
				RemoteImage(url: url, label: Text(photo.title))
					.aspectRatio(viewSize, contentMode: .fit)
					.frame(maxWidth: viewSize.width)
					.frame(maxWidth: .infinity)
					// The cache would also give this large image to the view with a target size.
					.imageCacheDisabled()
			} header: {
				Text("Without a target size")
			} footer: {
				Text("Keeps every pixel of the photo: \(memory(for: photoSize)) of memory.")
			}
			Section {
				RemoteImage(url: url, targetSize: viewSize, label: Text(photo.title))
					.aspectRatio(viewSize, contentMode: .fit)
					.frame(maxWidth: viewSize.width)
					.frame(maxWidth: .infinity)
			} header: {
				Text("With a target size")
			} footer: {
				Text("Looks the same, but keeps only the pixels that this screen can show: \(memory(for: viewSize, scale: displayScale)).")
			}
		}
		.navigationTitle("Target Size")
	}

	private var url: URL? {
		photo.url(width: Int(photoSize.width), height: Int(photoSize.height))
	}

	private func memory(for size: CGSize, scale: CGFloat = 1) -> String {
		let bytesPerPixel = 4.0
		let bytes = size.width * scale * size.height * scale * bytesPerPixel
		return Int64(bytes).formatted(.byteCount(style: .memory))
	}
}

#if DEBUG
#Preview {
	NavigationStack { TargetSizeScreen() }
		.imageDataLoader(PreviewImageDataLoader())
}
#endif
