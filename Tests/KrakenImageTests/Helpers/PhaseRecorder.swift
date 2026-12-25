//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
import KrakenImage
import SwiftUI

@MainActor
final class PhaseRecorder {
	enum Name: Equatable {
		case empty
		case loading
		case success
		case failure
	}

	private let names: AsyncStream<Name>
	private let namesContinuation: AsyncStream<Name>.Continuation
	private(set) var recordedNames = [Name]()
	private(set) var retry: @MainActor () -> Void = {}
	private var image: Image?

	init() {
		(names, namesContinuation) = AsyncStream.makeStream()
	}

	func record(_ phase: RemoteImagePhase) -> Text {
		switch phase {
		case .empty: append(.empty)

		case .loading: append(.loading)

		case let .success(image):
			self.image = image
			append(.success)

		case let .failure(_, retry):
			self.retry = retry
			append(.failure)
		}
		return Text(verbatim: "Phase")
	}

	private func append(_ name: Name) {
		recordedNames.append(name)
		namesContinuation.yield(name)
	}

	/// The size in points that the image has when it is not resizable.
	var imageSize: CGSize? {
		image.map { NSHostingController(rootView: $0).view.fittingSize }
	}

	var shownImage: CGImage? {
		image.flatMap { ImageRenderer(content: $0).cgImage }
	}

	func waitForImage(of size: CGSize) async -> Bool {
		for await name in names where name == .success {
			if imageSize == size {
				return true
			}
		}
		return false
	}

	func wait(for expected: Name) async -> Bool {
		for await name in names where name == expected {
			return true
		}
		return false
	}
}
#endif
