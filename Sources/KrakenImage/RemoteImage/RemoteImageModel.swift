//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation
import Observation

@MainActor
@Observable
final class RemoteImageModel {
	enum State {
		case empty
		case loading
		case loaded(DecodedImage)
		case failed(any Error)
	}

	private struct FinishedLoad {
		let key: ImageKey
		let result: Result<DecodedImage, any Error>
	}

	private(set) var attempt = 0
	private var finishedLoad: FinishedLoad?
	@ObservationIgnored private var latestLoadID = 0

	/// Loading is every URL with no finished load and no cached image, so a cancelled load leaves no state behind.
	/// The image of another URL shows only when both have the same cache key and loader. A failure shows only for its own
	/// URL and loader.
	func state(for request: ImageRequest?, in pipeline: ImagePipeline) -> State {
		guard let request else { return .empty }
		if let error = failure(for: pipeline.key(for: request)) {
			return .failed(error)
		}
		return bestImage(for: request, in: pipeline).map(State.loaded) ?? .loading
	}

	func needsLoad(_ request: ImageRequest?, in pipeline: ImagePipeline) -> Bool {
		guard let request else { return false }
		return bestImage(for: request, in: pipeline).map(request.isSatisfied) != true
	}

	/// Does nothing when the image that shows has enough pixels. If not, that image stays until the new one arrives,
	/// also when the new load fails.
	func load(_ request: ImageRequest?, with pipeline: ImagePipeline) async {
		latestLoadID += 1
		let shownImage = request.flatMap { bestImage(for: $0, in: pipeline) }
		if let request, let shownImage {
			// The cache can drop the image, so the model keeps it.
			if self.shownImage(for: request, in: pipeline) !== shownImage {
				finishedLoad = FinishedLoad(key: pipeline.key(for: request), result: .success(shownImage))
			}
			if request.isSatisfied(by: shownImage) {
				return
			}
		} else if finishedLoad != nil {
			// Observation notifies on every write, also when the value stays nil.
			finishedLoad = nil
		}
		guard let request else { return }

		let loadID = latestLoadID
		let result = await result(of: request, with: pipeline)
		guard !Task.isCancelled, loadID == latestLoadID else { return }
		if case .failure = result, shownImage != nil {
			return
		}
		finishedLoad = FinishedLoad(key: pipeline.key(for: request), result: result)
	}

	/// Does nothing unless the last load failed because of the connection. A connection that was never lost starts no load,
	/// because a server that is down would fail again and repeat without end.
	///
	/// Get the statuses before the load starts, because the connection can be lost and return while it runs.
	func retryWhenConnectionReturns(_ statuses: AsyncStream<Bool>) async {
		guard case let .failure(error) = finishedLoad?.result, isConnectionFailure(error) else { return }
		var isLost = false
		for await isConnected in statuses {
			// A stream still gives the values of its buffer to a cancelled task.
			guard !Task.isCancelled else { return }
			if isConnected, isLost {
				retry()
				return
			}
			isLost = !isConnected
		}
	}

	/// Does nothing unless the last load failed, so a second tap does not restart the new load.
	func retry() {
		guard case .failure = finishedLoad?.result else { return }
		finishedLoad = nil
		attempt += 1
	}

	private func bestImage(for request: ImageRequest, in pipeline: ImagePipeline) -> DecodedImage? {
		let shownImage = shownImage(for: request, in: pipeline)
		if let shownImage, request.isSatisfied(by: shownImage) {
			return shownImage
		}
		return pipeline.cachedImage(for: request) ?? shownImage ?? pipeline.cachedImageOfAnySize(for: request)
	}

	private func shownImage(for request: ImageRequest, in pipeline: ImagePipeline) -> DecodedImage? {
		guard let finishedLoad, case let .success(image) = finishedLoad.result else { return nil }
		let isSameImage = finishedLoad.key.request.url == request.url
			|| finishedLoad.key.inMemory == pipeline.key(for: request).inMemory
		return isSameImage ? image : nil
	}

	private func failure(for key: ImageKey) -> (any Error)? {
		guard let finishedLoad, finishedLoad.key.fullSize == key.fullSize else { return nil }
		guard case let .failure(error) = finishedLoad.result else { return nil }
		return error
	}

	private func isConnectionFailure(_ error: any Error) -> Bool {
		switch urlErrorCode(of: error) {
		case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
		     .secureConnectionFailed, .dataNotAllowed, .internationalRoamingOff, .callIsActive:
			true

		default:
			false
		}
	}

	/// A loader of the app can throw its own `URLError`.
	private func urlErrorCode(of error: any Error) -> URLError.Code? {
		if case let .connectionFailed(code) = error as? ImageLoadingError {
			return code
		}
		return (error as? URLError)?.code
	}

	private func result(of request: ImageRequest, with pipeline: ImagePipeline) async -> Result<DecodedImage, any Error> {
		do {
			return try await .success(pipeline.image(for: request))
		} catch {
			return .failure(error)
		}
	}
}
