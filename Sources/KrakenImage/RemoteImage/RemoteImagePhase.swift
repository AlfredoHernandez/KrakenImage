//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

public enum RemoteImagePhase: Sendable {
	/// There is no URL to load.
	case empty
	case loading
	/// SwiftUI ignores an `accessibilityLabel` on this image if `RemoteImage` has no label.
	case success(Image)
	/// The error is an `ImageLoadingError` or, with a loader of your own, the one that it threw.
	///
	/// `retry` does nothing once a new load has started.
	case failure(any Error, retry: @MainActor () -> Void)
}
