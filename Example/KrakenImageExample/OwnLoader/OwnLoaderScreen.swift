//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct OwnLoaderScreen: View {
	@State private var signature = 1
	private let photo = Photo.mountains

	var body: some View {
		LessonPage(lesson: .ownLoader, code: Self.code) {
			RemoteImage(url: url, label: Text(photo.title))
				.photoShape()
				.imageDataLoader(SignedImageDataLoader())
			Text(verbatim: "…?signature=\(signature)")
				.font(.callout.monospaced())
			Text("The URL changes, but the photo stays, with no spinner and no new download.")
				.font(.callout)
				.foregroundStyle(.secondary)
				.multilineTextAlignment(.center)
		} controls: {
			Button("New Signature") {
				signature += 1
			}
			.glassButton()
		}
	}

	private var url: URL? {
		photo.url(width: 1200, height: 800)?
			.appending(queryItems: [URLQueryItem(name: "signature", value: String(signature))])
	}

	private static let code = """
	struct SignedImageDataLoader: ImageDataLoader {
	    private let loader = URLSessionImageDataLoader()

	    func data(from url: URL) async throws -> Data {
	        try await loader.data(from: url)
	    }

	    // URLs with the same key share one image.
	    func cacheKey(for url: URL) -> URL {
	        guard var components = URLComponents(
	            url: url,
	            resolvingAgainstBaseURL: true
	        ) else { return url }
	        components.percentEncodedQueryItems?
	            .removeAll { $0.name == "signature" }
	        return components.url ?? url
	    }
	}

	// For every image inside the view.
	GalleryView()
	    .imageDataLoader(SignedImageDataLoader())
	"""
}
