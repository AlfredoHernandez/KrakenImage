//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

struct ImageRequest: Hashable {
	let url: URL
	/// Nil asks for the full size.
	let targetSize: PixelSize?
}
