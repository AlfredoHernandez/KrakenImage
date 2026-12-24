//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

/// Which URLs may use the response in the HTTP cache. A URL whose load failed may not, because `URLCache` also stores
/// error pages, and trying again would only read the same one.
struct StoredResponses {
	let areUsedByDefault: Bool
	private var exceptions = Set<URL>()

	init(areUsedByDefault: Bool) {
		self.areUsedByDefault = areUsedByDefault
	}

	func caching(for url: URL) -> HTTPCaching {
		exceptions.contains(url) == areUsedByDefault ? .reload : .standard
	}

	mutating func setUsed(_ isUsed: Bool, for url: URL) {
		if isUsed == areUsedByDefault {
			exceptions.remove(url)
		} else {
			exceptions.insert(url)
		}
	}
}
