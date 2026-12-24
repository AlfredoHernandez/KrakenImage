//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

public enum RemoteImagePhase: Sendable {
	/// There is no URL to load.
	case empty
	case loading
	/// The image is decorative for accessibility: add a label to it if it has a meaning.
	case success(Image)
	/// Call `retry` to load the image again. It does nothing once a new load has started.
	case failure(any Error, retry: @MainActor () -> Void)
}
