//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if DEBUG
import KrakenImage
import UIKit

/// Draws an image in code, so previews need no network.
struct PreviewImageDataLoader: ImageDataLoader {
	func data(from _: URL) async throws -> Data {
		let bounds = CGRect(x: 0, y: 0, width: 600, height: 400)
		return UIGraphicsImageRenderer(bounds: bounds).pngData { context in
			UIColor.systemTeal.setFill()
			context.fill(bounds)
			UIColor.systemYellow.setFill()
			context.cgContext.fillEllipse(in: bounds.insetBy(dx: 200, dy: 100))
		}
	}
}
#endif
