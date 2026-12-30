//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

// The compiler finds this doc comment only before the `#if`, where SwiftFormat makes it a normal one.
// swiftformat:disable:next docComments
/// A minor version can add cases, so a `switch` that lists all of them also needs `@unknown default`.
#if hasAttribute(nonexhaustive) // Swift 6.2.3 and later
@nonexhaustive
#endif
public enum ImageLoadingError: Error, Equatable, Sendable {
	/// The code is `.unknown` when the cause is not a `URLError`.
	case connectionFailed(URLError.Code)
	case unexpectedStatusCode(Int)
	case emptyData
	case invalidImageData
	/// The limit is 200 million pixels, or 50 million for a GIF. It can change in any version.
	case tooManyPixels
	/// The file passes the `downloadLimit` of the `URLSessionImageDataLoader`.
	case tooManyBytes
}
