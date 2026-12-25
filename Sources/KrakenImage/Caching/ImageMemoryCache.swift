//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics

@MainActor
protocol ImageMemoryCache {
	func image(for key: ImageKey) -> CGImage?
	/// The cache can drop any image at any time, also this one.
	func insert(_ image: CGImage, for key: ImageKey)
}
