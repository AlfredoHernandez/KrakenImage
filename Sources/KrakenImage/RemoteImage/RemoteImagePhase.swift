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
	/// `retry` does nothing once a new load has started.
	case failure(any Error, retry: @MainActor () -> Void)
}
