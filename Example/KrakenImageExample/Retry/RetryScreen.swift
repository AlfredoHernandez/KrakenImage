//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct RetryScreen: View {
	@State private var loader = FirstRequestFailsLoader()
	private let photo = Photo.lake
	private let viewSize = CGSize(width: 300, height: 200)

	var body: some View {
		List {
			Section {
				RemoteImage(url: photo.url(width: 1800, height: 1200), targetSize: viewSize, label: Text(photo.title))
					.aspectRatio(viewSize, contentMode: .fit)
					.frame(maxWidth: viewSize.width)
					.frame(maxWidth: .infinity)
					.imageDataLoader(loader)
			} footer: {
				Text("The first request asks for a photo that does not exist, so the server answers 404. The next one asks for the right photo.")
			}
		}
		.navigationTitle("Retry")
	}
}
