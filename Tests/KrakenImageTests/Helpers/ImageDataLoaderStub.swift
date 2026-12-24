//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import KrakenImage

struct ImageDataLoaderStub: ImageDataLoader {
	let data: Data

	func data(from _: URL) async throws -> Data {
		data
	}
}
