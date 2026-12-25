//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

// swiftformat:disable:next docComments
/// A minor version can add cases, so a `switch` that lists all of them also needs `@unknown default`.
#if hasAttribute(nonexhaustive) // Swift 6.2.3 and later
@nonexhaustive
#endif
public enum RemoteImagePhase: Sendable {
	/// There is no URL to load.
	case empty
	case loading
	/// An animated image gives this phase again for each frame.
	///
	/// SwiftUI ignores an `accessibilityLabel` on this image if `RemoteImage` has no label.
	case success(Image)
	/// The error is an `ImageLoadingError` or, with a loader of your own, the one that it threw.
	///
	/// `retry` does nothing once a new load has started. After a failure of the connection, a new load starts on its own if
	/// the device loses its connection and gets it back.
	case failure(any Error, retry: @MainActor () -> Void)
}
