//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

public enum ImageLoadingError: Error, Equatable, Sendable {
	/// The code is `.unknown` when the cause is not a `URLError`.
	case connectionFailed(URLError.Code)
	case unexpectedStatusCode(Int)
	case emptyData
	case invalidImageData
}
