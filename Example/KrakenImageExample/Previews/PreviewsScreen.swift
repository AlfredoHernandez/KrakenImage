//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PreviewsScreen: View {
	private enum Sample: String, CaseIterable, Identifiable {
		case image = "Image"
		case loading = "Loading"
		case failure = "Failure"

		var id: Self {
			self
		}

		var loader: SampleImageDataLoader {
			switch self {
			case .image: .image
			case .loading: .loading
			case .failure: .failure
			}
		}
	}

	@State private var sample = Sample.image

	var body: some View {
		LessonPage(lesson: .previews, code: code) {
			RemoteImage(url: URL(string: "https://example.com/photo.jpg"), label: Text("Sample image"))
				.photoShape()
				.imageDataLoader(sample.loader)
				.id(sample)
		} controls: {
			GlassPicker("Result", selection: $sample, options: Sample.allCases.map { ($0, $0.rawValue) })
		}
	}

	private var code: String {
		"""
		#Preview {
		    PhotoCard(url: URL(string: "https://example.com/photo.jpg"))
		        .imageDataLoader(SampleImageDataLoader.\(sample))
		}
		"""
	}
}

#Preview {
	NavigationStack { PreviewsScreen() }
}
