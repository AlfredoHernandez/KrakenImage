//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import ImageIO

/// Keeps the source open, because ImageIO draws many frames on top of the one before.
actor AnimationFrameDecoder {
	private let animation: ImageAnimation
	private lazy var source = CGImageSourceCreateWithData(animation.data as CFData, nil)

	init(_ animation: ImageAnimation) {
		self.animation = animation
	}

	/// Nil when the data of the frame is not valid.
	func frame(at index: Int) -> CGImage? {
		source.flatMap { ImageDecoder.frame(at: index, of: $0, longestSide: animation.longestSide) }
	}
}
