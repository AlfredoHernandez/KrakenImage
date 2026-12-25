//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct AnimatedImagesScreen: View {
	@State private var isPlaying = true

	var body: some View {
		LessonPage(lesson: .animatedImages, code: code) {
			RemoteImage(url: Bundle.main.url(forResource: "sunrise", withExtension: "gif"), label: Text("The sun over two hills"))
				.photoShape()
				.imageAnimationDisabled(!isPlaying)
		} controls: {
			Button(isPlaying ? "Stop" : "Play", systemImage: isPlaying ? "stop.fill" : "play.fill") {
				isPlaying.toggle()
			}
			.glassButton()
		}
	}

	private var code: String {
		isPlaying ? "RemoteImage(url: gifURL)" : "RemoteImage(url: gifURL)\n    .imageAnimationDisabled()"
	}
}

#Preview {
	NavigationStack { AnimatedImagesScreen() }
}
