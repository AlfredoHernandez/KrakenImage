//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation
import Observation

@MainActor
@Observable
final class RemoteImageModel {
	enum State {
		case empty
		case loading
		case loaded(CGImage)
		case failed(any Error)
	}

	private struct FinishedLoad {
		let request: ImageRequest
		let result: Result<CGImage, any Error>
	}

	private(set) var attempt = 0
	private var finishedLoad: FinishedLoad?
	@ObservationIgnored private var latestLoadID = 0

	/// Loading is every URL with no finished load, so a cancelled load leaves no state behind and the
	/// result of one URL never shows for another.
	func state(for url: URL?) -> State {
		guard let url else { return .empty }
		guard let finishedLoad, finishedLoad.request.url == url else { return .loading }
		return switch finishedLoad.result {
		case let .success(image): .loaded(image)
		case let .failure(error): .failed(error)
		}
	}

	/// Does nothing when the image that shows has enough pixels. If not, that image stays until the new one arrives,
	/// also when the new load fails.
	func load(_ request: ImageRequest?, with loader: any ImageDataLoader) async {
		latestLoadID += 1
		let shownImage = image(for: request?.url)
		if let request, let shownImage, hasEnoughPixels(shownImage, for: request) {
			return
		}
		// Observation notifies on every write, also when the value stays nil.
		if shownImage == nil, finishedLoad != nil {
			finishedLoad = nil
		}
		guard let request else { return }

		let loadID = latestLoadID
		let result = await result(of: request, with: loader)
		guard !Task.isCancelled, loadID == latestLoadID else { return }
		if case .failure = result, shownImage != nil {
			return
		}
		finishedLoad = FinishedLoad(request: request, result: result)
	}

	/// Does nothing unless the last load failed, so a second tap does not restart the new load.
	func retry() {
		guard case .failure = finishedLoad?.result else { return }
		finishedLoad = nil
		attempt += 1
	}

	private func image(for url: URL?) -> CGImage? {
		guard case let .loaded(image) = state(for: url) else { return nil }
		return image
	}

	private func hasEnoughPixels(_ image: CGImage, for request: ImageRequest) -> Bool {
		// The decoder makes an image that covers its target or keeps every pixel.
		let isFullSize = finishedLoad?.request.targetSize?.isCovered(by: image) != true
		return isFullSize || request.targetSize?.isCovered(by: image) == true
	}

	private func result(of request: ImageRequest, with loader: any ImageDataLoader) async -> Result<CGImage, any Error> {
		do {
			let data = try await loader.data(from: request.url)
			return try await .success(ImageDecoder.decode(data, covering: request.targetSize))
		} catch {
			return .failure(error)
		}
	}
}
