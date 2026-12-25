//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@MainActor
protocol ImageMemoryCache: AnyObject {
	/// In bytes.
	var limit: Int { get set }

	func image(for key: ImageKey) -> DecodedImage?
	/// The cache can drop any image at any time, also this one.
	func insert(_ image: DecodedImage, for key: ImageKey)
	func removeImage(for key: ImageKey)
}
