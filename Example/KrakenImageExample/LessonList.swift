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
							Label {
								Text(lesson.title)
							} icon: {
								Image(systemName: lesson.systemImage)
									.foregroundStyle(Color.brand)
							}
							.lessonRow(isInSidebar: horizontalSizeClass == .regular, isSelected: lesson == selection)
						}
					}
				}
				Section {
					Text("Photos from picsum.photos, under the Unsplash license.")
						.font(.footnote)
						.foregroundStyle(Color.secondaryText)
						.lineLimit(nil)
						.fixedSize(horizontal: false, vertical: true)
						.selectionDisabled()
						.listRowBackground(Color.clear)
				}
			}
			.scrollContentBackground(.hidden)
			.oceanTheme()
			.navigationTitle("Kraken Image")
			.navigationSplitViewColumnWidth(min: 200, ideal: 230)
		} detail: {
			// Without the stack, on an iPhone, SwiftUI cancels the tasks of the second lesson that opens, and its images never load.
			NavigationStack {
				if let selection {
					LessonScreen(lesson: selection)
				} else {
					ContentUnavailableView("Choose a Lesson", systemImage: "photo.on.rectangle")
						.oceanTheme()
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

private extension View {
	@ViewBuilder
	func lessonRow(isInSidebar: Bool, isSelected: Bool) -> some View {
		#if os(macOS)
		self
		#else
		if isInSidebar {
			// A row with its own background does not show the selection of the system.
			listRowBackground(Capsule().fill(isSelected ? Color.brand.opacity(0.25) : .clear))
		} else {
			listRowBackground(Color.card)
		}
		#endif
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
