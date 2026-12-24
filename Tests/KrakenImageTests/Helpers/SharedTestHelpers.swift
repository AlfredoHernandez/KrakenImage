//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

func anyNSError() -> NSError {
	NSError(domain: "any error", code: 0)
}

func anyURL() -> URL {
	URL(string: "http://any-url.com")!
}

func invalidURL() -> URL? {
	// Newer SDKs percent-encode strings like "invalid url"; an empty string is still rejected.
	URL(string: "")
}

func anyData() -> Data {
	Data("any data".utf8)
}
