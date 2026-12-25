//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct LessonList: View {
	@Environment(\.horizontalSizeClass) private var horizontalSizeClass
	@State private var selection: Lesson?

	var body: some View {
		NavigationSplitView {
			List(selection: $selection) {
				ForEach(Lesson.Group.allCases) { group in
					Section(group.rawValue) {
						ForEach(group.lessons) { lesson in
							Label(lesson.title, systemImage: lesson.systemImage)
						}
					}
				}
				Section {
					Text("Photos from picsum.photos, under the Unsplash license.")
						.font(.footnote)
						.foregroundStyle(.secondary)
						.lineLimit(nil)
						.fixedSize(horizontal: false, vertical: true)
						.selectionDisabled()
				}
			}
			.navigationTitle("KrakenImage")
			.navigationSplitViewColumnWidth(min: 200, ideal: 230)
		} detail: {
			// Without the stack, on an iPhone, SwiftUI cancels the tasks of the second lesson that opens, and its images never load.
			NavigationStack {
				if let selection {
					LessonScreen(lesson: selection)
				} else {
					ContentUnavailableView("Choose a Lesson", systemImage: "photo.on.rectangle")
				}
			}
		}
		.onAppear {
			// On an iPhone, a selection would open its lesson over the list.
			if horizontalSizeClass != .compact, selection == nil {
				selection = .showImage
			}
		}
	}
}

private struct LessonScreen: View {
	let lesson: Lesson

	var body: some View {
		switch lesson {
		case .showImage: ShowImageScreen()
		case .phases: PhasesScreen()
		case .retry: RetryScreen()
		case .animatedImages: AnimatedImagesScreen()
		case .imageSize: ImageSizeScreen()
		case .prefetch: PrefetchScreen()
		case .cache: CacheScreen()
		case .ownLoader: OwnLoaderScreen()
		case .withoutView: WithoutViewScreen()
		case .previews: PreviewsScreen()
		}
	}
}

#Preview {
	LessonList()
}
