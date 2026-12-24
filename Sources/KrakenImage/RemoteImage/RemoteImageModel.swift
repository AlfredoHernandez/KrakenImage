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
		let url: URL
		let result: Result<CGImage, any Error>
	}

	/// Changes when a retry needs a new load.
	private(set) var attempt = 0
	private var finishedLoad: FinishedLoad?
	@ObservationIgnored private var latestLoadID = 0

	/// Loading is every URL with no finished load, so a cancelled load leaves no state behind and the
	/// result of one URL never shows for another.
	func state(for url: URL?) -> State {
		guard let url else { return .empty }
		guard let finishedLoad, finishedLoad.url == url else { return .loading }
		return switch finishedLoad.result {
		case let .success(image): .loaded(image)
		case let .failure(error): .failed(error)
		}
	}

	/// Does nothing when the image of this URL is already loaded.
	func load(_ url: URL?, with loader: any ImageDataLoader) async {
		if case .loaded = state(for: url) {
			return
		}
		latestLoadID += 1
		// Observation notifies on every write, also when the value stays nil.
		if finishedLoad != nil {
			finishedLoad = nil
		}
		guard let url else { return }

		let loadID = latestLoadID
		let result = await result(of: url, with: loader)
		guard !Task.isCancelled, loadID == latestLoadID else { return }
		finishedLoad = FinishedLoad(url: url, result: result)
	}

	/// Does nothing unless the last load failed, so a second tap does not restart the new load.
	func retry() {
		guard case .failure = finishedLoad?.result else { return }
		finishedLoad = nil
		attempt += 1
	}

	private func result(of url: URL, with loader: any ImageDataLoader) async -> Result<CGImage, any Error> {
		do {
			return try await .success(ImageDecoder.decode(loader.data(from: url)))
		} catch {
			return .failure(error)
		}
	}
}
