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

	/// Loading is every URL with no finished load and no cached image, so a cancelled load leaves no state behind and
	/// the result of one URL never shows for another.
	func state(for request: ImageRequest?, in pipeline: ImagePipeline) -> State {
		guard let request else { return .empty }
		if case let .failure(error) = finishedResult(for: request.url) {
			return .failed(error)
		}
		return bestImage(for: request, in: pipeline).map(State.loaded) ?? .loading
	}

	/// Does nothing when the image that shows has enough pixels. If not, that image stays until the new one arrives,
	/// also when the new load fails.
	func load(_ request: ImageRequest?, with pipeline: ImagePipeline) async {
		latestLoadID += 1
		let shownImage = shownImage(for: request?.url)
		if let request, let shownImage, hasEnoughPixels(shownImage, for: request) {
			return
		}
		// Observation notifies on every write, also when the value stays nil.
		if shownImage == nil, finishedLoad != nil {
			finishedLoad = nil
		}
		guard let request else { return }

		let loadID = latestLoadID
		let result = await result(of: request, with: pipeline)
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

	private func bestImage(for request: ImageRequest, in pipeline: ImagePipeline) -> CGImage? {
		let shownImage = shownImage(for: request.url)
		if let shownImage, hasEnoughPixels(shownImage, for: request) {
			return shownImage
		}
		return pipeline.cachedImage(for: request) ?? shownImage
	}

	private func shownImage(for url: URL?) -> CGImage? {
		try? finishedResult(for: url)?.get()
	}

	private func finishedResult(for url: URL?) -> Result<CGImage, any Error>? {
		finishedLoad?.request.url == url ? finishedLoad?.result : nil
	}

	private func hasEnoughPixels(_ image: CGImage, for request: ImageRequest) -> Bool {
		finishedLoad?.request.isFullSize(image) == true || request.targetSize?.isCovered(by: image) == true
	}

	private func result(of request: ImageRequest, with pipeline: ImagePipeline) async -> Result<CGImage, any Error> {
		do {
			return try await .success(pipeline.image(for: request))
		} catch {
			return .failure(error)
		}
	}
}
