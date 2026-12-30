//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

/// A modifier of its own, so a new count does not run the content of every `RemoteImage` again.
struct FailedImageRetry: ViewModifier {
	@Environment(\.imageCache) private var cache
	let retry: () -> Void

	func body(content: Content) -> some View {
		content.onChange(of: (cache ?? .shared).failedImageRetries.count, retry)
	}
}
