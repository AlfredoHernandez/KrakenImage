//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct LessonPage<Demo: View, Controls: View>: View {
	let lesson: Lesson
	let code: String
	@ViewBuilder let demo: Demo
	@ViewBuilder let controls: Controls

	var body: some View {
		Group {
			if Controls.self == EmptyView.self {
				page
			} else {
				page.floatingControls { controls }
			}
		}
		.oceanTheme()
	}

	private var page: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 24) {
				Text(lesson.summary)
				VStack(spacing: 16) {
					demo
				}
				.frame(maxWidth: .infinity)
				CodeCard(code: code)
			}
			.frame(maxWidth: 640)
			.padding(.vertical, 20)
			.scenePadding(.horizontal)
			.frame(maxWidth: .infinity)
		}
		.navigationTitle(lesson.title)
	}
}

extension LessonPage where Controls == EmptyView {
	init(lesson: Lesson, code: String, @ViewBuilder demo: () -> Demo) {
		self.init(lesson: lesson, code: code, demo: demo) { EmptyView() }
	}
}

#if DEBUG
#Preview {
	NavigationStack {
		LessonPage(lesson: .showImage, code: "RemoteImage(url: url)") {
			RemoteImage(url: Photo.lake.url(width: 600, height: 400))
				.photoShape()
		} controls: {
			Button("Start Over") {}
				.glassButton()
		}
	}
	.imageDataLoader(SampleImageDataLoader.image)
}
#endif
