//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@MainActor
final class ImagePrefetcher {
	/// With HTTP/1.1, `URLSession` opens up to 6 connections to each host by default, so most of them stay free for the
	/// images that show.
	private static let maximumRunningLoads = 2

	private var waiting = [ImageRequest]()
	private var running = [ImageKey: Task<Void, Never>]()
	/// Also has the failures. It keeps a list that changes while the user scrolls from loading again an image that failed
	/// or that the cache dropped.
	private var finished = Set<ImageKey>()

	/// Replaces the list: the loads that are in both go on, and the others stop.
	func prefetch(_ requests: [ImageRequest], with pipeline: ImagePipeline) {
		// The view can disappear before its task starts, and then nothing would stop the loads.
		guard !Task.isCancelled else { return }
		forgetLoads(except: Set(requests.map(pipeline.key)))
		waiting = requests
		startNextLoads(with: pipeline)
	}

	func stop() {
		forgetLoads(except: [])
	}

	private func forgetLoads(except keys: Set<ImageKey>) {
		finished.formIntersection(keys)
		for (key, load) in running where !keys.contains(key) {
			load.cancel()
			running[key] = nil
		}
	}

	private func startNextLoads(with pipeline: ImagePipeline) {
		while running.count < Self.maximumRunningLoads, !waiting.isEmpty {
			let request = waiting.removeFirst()
			let key = pipeline.key(for: request)
			guard running[key] == nil, !finished.contains(key) else { continue }
			running[key] = Task(priority: .low) {
				_ = try? await pipeline.image(for: request)
				// A cancelled load has already lost its place, which can belong to a new load of the same image.
				guard !Task.isCancelled else { return }
				running[key] = nil
				finished.insert(key)
				startNextLoads(with: pipeline)
			}
		}
	}
}
