//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
	@Entry var isImageAnimationDisabled = false
	@Entry var imageAnimationClock: any Clock<Duration> = ContinuousClock()
}

public extension View {
	/// Makes every `RemoteImage` inside this view show only the first frame of an animated image, such as a GIF.
	///
	/// They also show only that frame when the user turns on Reduce Motion or turns off Animated Images in the settings.
	func imageAnimationDisabled(_ isDisabled: Bool = true) -> some View {
		environment(\.isImageAnimationDisabled, isDisabled)
	}
}

@MainActor
struct ImageAnimationEnvironment: DynamicProperty {
	@Environment(\.isImageAnimationDisabled) private var isDisabled
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.accessibilityPlayAnimatedImages) private var playsAnimatedImages
	@Environment(\.imageAnimationClock) var clock

	var isEnabled: Bool {
		Self.isEnabled(isDisabled: isDisabled, reduceMotion: reduceMotion, playsAnimatedImages: playsAnimatedImages)
	}

	nonisolated static func isEnabled(isDisabled: Bool, reduceMotion: Bool, playsAnimatedImages: Bool) -> Bool {
		!isDisabled && !reduceMotion && playsAnimatedImages
	}
}
