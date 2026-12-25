//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct PhasesScreen: View {
	private enum Example: String, CaseIterable, Identifiable {
		case photo = "Photo"
		case missing = "Error"
		case noURL = "No URL"

		var id: Self {
			self
		}

		var photo: Photo? {
			switch self {
			case .photo: .canal
			case .missing: .missing
			case .noURL: nil
			}
		}
	}

	@State private var example = Example.photo

	var body: some View {
		LessonPage(lesson: .phases, code: Self.code) {
			RemoteImage(
				url: example.photo?.url(width: 1800, height: 1200),
				targetSize: PhotoCardContent.size,
				label: example.photo.map { Text($0.title) },
			) { phase in
				PhotoCardContent(phase: phase)
			}
		} controls: {
			GlassPicker("Example", selection: $example, options: Example.allCases.map { ($0, $0.rawValue) })
		}
	}

	private static let code = """
	RemoteImage(
	    url: url,
	    targetSize: CGSize(width: 300, height: 200),
	    label: Text("Boats on a canal")
	) { phase in
	    switch phase {
	    case .empty:
	        Text("No photo yet")
	    case .loading:
	        ProgressView("Loading photo…")
	    case let .success(image):
	        image.resizable().scaledToFit()
	    case let .failure(error, retry):
	        VStack {
	            Text(error.localizedDescription)
	            Button("Reload", action: retry)
	        }
	    @unknown default:
	        EmptyView()
	    }
	}
	"""
}

#if DEBUG
#Preview {
	NavigationStack { PhasesScreen() }
		.imageDataLoader(SampleImageDataLoader.image)
}
#endif
