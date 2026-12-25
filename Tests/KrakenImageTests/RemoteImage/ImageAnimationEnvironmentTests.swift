//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Testing

struct ImageAnimationEnvironmentTests {
	@Test(arguments: [
		(false, false, true, true),
		(true, false, true, false),
		(false, true, true, false),
		(false, false, false, false),
	])
	func `Images move only if the app and both settings of the user allow it`(
		isDisabled: Bool,
		reduceMotion: Bool,
		playsAnimatedImages: Bool,
		expected: Bool,
	) {
		let isEnabled = ImageAnimationEnvironment.isEnabled(
			isDisabled: isDisabled,
			reduceMotion: reduceMotion,
			playsAnimatedImages: playsAnimatedImages,
		)

		#expect(isEnabled == expected)
	}
}
