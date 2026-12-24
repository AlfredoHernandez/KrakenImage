//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

public enum RemoteImagePhase: Sendable {
	/// There is no URL to load.
	case empty
	case loading
	/// The image has the label that `RemoteImage` got. Without one it is decorative, and SwiftUI ignores an
	/// `accessibilityLabel` on it.
	case success(Image)
	/// Call `retry` to load the image again. It does nothing once a new load has started.
	case failure(any Error, retry: @MainActor () -> Void)
}
