//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Observation

@MainActor
@Observable
final class ImageAnimator {
	private struct ShownFrame {
		let image: DecodedImage
		let frame: CGImage
	}

	private var shownFrame: ShownFrame?

	func frame(of image: DecodedImage) -> CGImage {
		guard let shownFrame, shownFrame.image === image else { return image.cgImage }
		return shownFrame.frame
	}

	/// Shows the frames from the first one until the last play ends, the task is cancelled or a frame is not valid. The
	/// last one stays. An image without an animation, or nil, only goes back to the first frame.
	func play(_ image: DecodedImage?, on clock: some Clock<Duration>) async {
		if shownFrame != nil {
			shownFrame = nil
		}
		guard let image, let animation = image.animation else { return }

		let decoder = AnimationFrameDecoder(animation)
		var index = 0
		var finishedPlays = 0
		var deadline = clock.now
		while true {
			let delay = animation.delays[index]
			deadline = deadline.advanced(by: delay)
			index = (index + 1) % animation.delays.count
			if index == 0 {
				finishedPlays += 1
				guard finishedPlays != animation.playCount else { return }
			}
			guard let frame = await decoder.frame(at: index) else { return }
			do {
				try await clock.sleep(until: deadline, tolerance: nil)
			} catch {
				return
			}
			guard !Task.isCancelled else { return }
			shownFrame = ShownFrame(image: image, frame: frame)

			// A small delay is made up for in the next frame. After a long one, such as when the app was in the background,
			// the frames would run to catch up.
			let now = clock.now
			if deadline.duration(to: now) > animation.delays[index] {
				deadline = now
			}
		}
	}
}
