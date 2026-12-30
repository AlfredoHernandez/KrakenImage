//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct WithoutViewScreen: View {
	@State private var loadCount = 0
	@State private var image: CGImage?
	@State private var message: String?
	/// No other lesson loads this photo at this size with the default loader. The cache would give a larger one.
	private let photo = Photo.mountains

	var body: some View {
		LessonPage(lesson: .withoutView, code: Self.code) {
			if let image {
				Image(image, scale: 1, label: Text(photo.title))
					.resizable()
					.photoShape(maxWidth: 240)
				Text(verbatim: "\(image.width) × \(image.height)")
					.font(.callout.monospaced())
			} else {
				Image(systemName: "photo")
					.font(.largeTitle)
					.foregroundStyle(Color.secondaryText)
					.frame(maxWidth: .infinity, maxHeight: .infinity)
					.background(Color.card)
					.photoShape(maxWidth: 240)
					.accessibilityHidden(true)
			}
			if let message {
				DemoNote(message)
			}
		} controls: {
			if let image {
				ShareLink(item: Image(decorative: image, scale: 1), preview: SharePreview(photo.title))
					.glassButton()
			} else {
				Button("Load the Photo") {
					loadCount += 1
				}
				.glassButton()
			}
		}
		.task(id: loadCount) {
			guard loadCount > 0 else { return }
			await load()
		}
	}

	private func load() async {
		guard let url = photo.url(width: 1200, height: 800) else { return }
		message = "Loading…"
		do {
			image = try await ImageCache.shared.image(from: url, targetPixelSize: CGSize(width: 600, height: 400))
			message = nil
		} catch is CancellationError {
			// A second tap already wrote the message of its own load.
		} catch {
			message = error.localizedDescription
		}
	}

	private static let code = """
	let image = try await ImageCache.shared.image(
	    from: url,
	    targetPixelSize: CGSize(width: 600, height: 400)
	)

	ShareLink(
	    item: Image(decorative: image, scale: 1),
	    preview: SharePreview("Snowy mountains")
	)
	"""
}
