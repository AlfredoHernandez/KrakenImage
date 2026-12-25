//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import KrakenImage
import SwiftUI

struct AnimatedImagesScreen: View {
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.accessibilityPlayAnimatedImages) private var playsAnimatedImages
	@State private var isPlaying = true

	var body: some View {
		LessonPage(lesson: .animatedImages, code: code) {
			RemoteImage(url: Bundle.main.url(forResource: "sunrise", withExtension: "gif"), label: Text("The sun over two hills"))
				.photoShape()
				.imageAnimationDisabled(!isPlaying)
			if !canPlay {
				DemoNote("The settings of your device keep this image still.")
			}
		} controls: {
			Button(isPlaying && canPlay ? "Stop" : "Play", systemImage: isPlaying && canPlay ? "stop.fill" : "play.fill") {
				isPlaying.toggle()
			}
			.glassButton()
			.disabled(!canPlay)
		}
	}

	private var canPlay: Bool {
		!reduceMotion && playsAnimatedImages
	}

	private var code: String {
		isPlaying ? "RemoteImage(url: gifURL)" : "RemoteImage(url: gifURL)\n    .imageAnimationDisabled()"
	}
}

#Preview {
	NavigationStack { AnimatedImagesScreen() }
}
