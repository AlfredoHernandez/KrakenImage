//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct ShowImageScreen: View {
	@State private var contentMode = ContentMode.fit
	private let photo = Photo.lake

	var body: some View {
		LessonPage(lesson: .showImage, code: code) {
			RemoteImage(url: photo.url(width: 1200, height: 800), contentMode: contentMode, label: Text(photo.title))
				.frame(width: 240, height: 240)
				.background(.quaternary)
				.clipShape(.rect(cornerRadius: 16))
			Text(contentMode == .fit ? "Fit shows the whole photo." : "Fill covers the space and cuts the rest.")
				.font(.callout)
				.foregroundStyle(.secondary)
		} controls: {
			GlassPicker("Content mode", selection: $contentMode, options: [(.fit, "Fit"), (.fill, "Fill")])
		}
	}

	private var code: String {
		"""
		RemoteImage(
		    url: url,
		    contentMode: \(contentMode == .fit ? ".fit" : ".fill"),
		    label: Text("\(photo.title)")
		)
		.frame(width: 240, height: 240)
		"""
	}
}

#if DEBUG
#Preview {
	NavigationStack { ShowImageScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
