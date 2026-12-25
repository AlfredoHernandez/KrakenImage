//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

enum Lesson: String, CaseIterable, Identifiable {
	case showImage
	case phases
	case retry
	case animatedImages
	case imageSize
	case prefetch
	case cache
	case ownLoader
	case withoutView
	case previews

	enum Group: String, CaseIterable, Identifiable {
		case basics = "Basics"
		case performance = "Fast and light"
		case advanced = "Go further"

		var id: Self {
			self
		}

		var tint: Color {
			switch self {
			case .basics: .blue
			case .performance: .teal
			case .advanced: .indigo
			}
		}

		var lessons: [Lesson] {
			Lesson.allCases.filter { $0.group == self }
		}
	}

	var id: Self {
		self
	}

	var group: Group {
		switch self {
		case .showImage, .phases, .retry, .animatedImages: .basics
		case .imageSize, .prefetch, .cache: .performance
		case .ownLoader, .withoutView, .previews: .advanced
		}
	}

	var title: String {
		switch self {
		case .showImage: "Show an Image"
		case .phases: "Your Own Views"
		case .retry: "Errors and Retry"
		case .animatedImages: "Animated Images"
		case .imageSize: "Image Size"
		case .prefetch: "Prefetch"
		case .cache: "Cache"
		case .ownLoader: "Your Own Loader"
		case .withoutView: "Load Without a View"
		case .previews: "Previews and Tests"
		}
	}

	var systemImage: String {
		switch self {
		case .showImage: "photo"
		case .phases: "paintbrush"
		case .retry: "arrow.clockwise"
		case .animatedImages: "play.circle"
		case .imageSize: "arrow.down.right.and.arrow.up.left"
		case .prefetch: "square.stack.3d.down.right"
		case .cache: "internaldrive"
		case .ownLoader: "key"
		case .withoutView: "square.and.arrow.up"
		case .previews: "eye"
		}
	}

	var summary: String {
		switch self {
		case .showImage:
			"Give RemoteImage a URL and a size. It shows a spinner while the image loads. VoiceOver reads the label."

		case .phases:
			"Switch over the phase to show your own views while the image loads, when it is ready and when it fails."

		case .retry:
			"When an image fails, the view shows a button to try again. If the device was offline, the image also loads on its own when the connection returns."

		case .animatedImages:
			"A GIF plays with no extra code. It stays still when the user turns on Reduce Motion, or when you say so."

		case .imageSize:
			"A photo from the web can have many more pixels than the screen needs. RemoteImage keeps only the ones for its view, so it uses much less memory."

		case .prefetch:
			"Load the next images before the user scrolls to them. Say which URLs come next, and they are ready in time."

		case .cache:
			"Images stay in memory and on disk, so they show at once the next time. You can remove one image, or all of them."

		case .ownLoader:
			"Write a loader to change how the data loads. This one is for URLs with a signature that changes: they all share one image in memory."

		case .withoutView:
			"Get the image itself, for example to share it. It uses the same cache as the views. A widget can use it too, but with a cache of its own."

		case .previews:
			"In previews and tests, use a loader that never touches the network. Choose the result that you want to see."
		}
	}
}
