//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
	/// Nil means the shared cache, which cannot be a default value here because it is on the main actor.
	@Entry var imageCache: ImageCache?
	@Entry var isImageCacheDisabled = false
}

public extension View {
	/// Makes every `RemoteImage` inside this view load without `ImageCache`: each one downloads its image, also when
	/// another view already has it, and keeps nothing for later.
	///
	/// A loader with its own `URLSession` can still store responses in the HTTP cache of that session.
	func imageCacheDisabled(_ isDisabled: Bool = true) -> some View {
		environment(\.isImageCacheDisabled, isDisabled)
	}
}
