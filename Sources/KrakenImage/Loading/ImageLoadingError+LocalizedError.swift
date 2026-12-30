//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

extension ImageLoadingError: LocalizedError {
	public var errorDescription: String? {
		String(localized: text)
	}

	var text: LocalizedStringResource {
		LocalizedStringResource(textKey, bundle: .atURL(Bundle.module.bundleURL))
	}

	private var textKey: String.LocalizationValue {
		switch self {
		case .connectionFailed(.notConnectedToInternet): "There is no internet connection."
		case .connectionFailed(.timedOut): "The server took too long to answer."
		case .connectionFailed: "The connection to the server failed."
		// As a string, so that it gets no thousands separator.
		case let .unexpectedStatusCode(code): "The server answered with the error \(String(code))."
		case .emptyData: "The server sent an empty image."
		case .invalidImageData: "The image is damaged or has an unknown format."
		case .tooManyPixels, .tooManyBytes: "The image is too large."
		}
	}
}
