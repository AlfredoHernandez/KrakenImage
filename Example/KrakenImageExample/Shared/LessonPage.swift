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
		ScrollView {
			VStack(alignment: .leading, spacing: 24) {
				Text(lesson.summary)
					.foregroundStyle(.secondary)
				VStack(spacing: 16) {
					demo
				}
				.frame(maxWidth: .infinity)
				CodeCard(code: code)
			}
			.frame(maxWidth: 640)
			.padding(20)
			.frame(maxWidth: .infinity)
		}
		.floatingControls { controls }
		.background {
			LinearGradient(
				colors: [lesson.group.tint.opacity(0.28), lesson.group.tint.opacity(0.06)],
				startPoint: .topLeading,
				endPoint: .bottomTrailing,
			)
			.ignoresSafeArea()
		}
		.tint(lesson.group.tint)
		.navigationTitle(lesson.title)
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
