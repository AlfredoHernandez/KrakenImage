//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct RetryScreen: View {
	@State private var loader = FirstRequestFailsLoader()
	private let photo = Photo.lake

	var body: some View {
		LessonPage(lesson: .retry, code: Self.code) {
			RemoteImage(url: photo.url(width: 1200, height: 800), label: Text(photo.title))
				.photoShape()
				.imageDataLoader(loader)
				.id(ObjectIdentifier(loader))
			Text("Here the first request always fails. Try again to see the photo.")
				.font(.callout)
				.foregroundStyle(.secondary)
		} controls: {
			Button("Start Over") {
				loader = FirstRequestFailsLoader()
			}
			.glassButton()
		}
	}

	private static let code = """
	// The button to try again is built in.
	RemoteImage(url: url, label: Text("Lake"))
	    .aspectRatio(3 / 2, contentMode: .fit)
	"""
}
