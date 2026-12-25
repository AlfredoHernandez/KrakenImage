//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

@MainActor
final class StoredResponses {
	struct Download {
		let data: Data
		fileprivate let source: Source
	}

	fileprivate struct Source {
		let url: URL
		let responseURLs = ResponseURLs()
		let usableResponses: UsableResponses
	}

	/// `URLCache` removes a response some time after it is asked to, so until then it could still serve it.
	@MainActor
	fileprivate final class UsableResponses {
		private let areUsableByDefault: Bool
		private var exceptions = Set<URL>()

		init(areUsableByDefault: Bool) {
			self.areUsableByDefault = areUsableByDefault
		}

		func contains(_ url: URL) -> Bool {
			exceptions.contains(url) != areUsableByDefault
		}

		func set(_ isUsable: Bool, for url: URL) {
			if isUsable == areUsableByDefault {
				exceptions.remove(url)
			} else {
				exceptions.insert(url)
			}
		}
	}

	let cache: URLCache?
	/// How many times the cache was cleared.
	private(set) var generation = 0
	private var runningGenerations = [Int]()
	private var usableResponses = UsableResponses(areUsableByDefault: true)

	init(cache: URLCache?) {
		self.cache = cache
	}

	func removeAll() {
		generation += 1
		removeStoredResponses()
	}

	/// - Parameter generation: The one when the caller was created, which can be older than the last clear.
	func download(_ url: URL, with loader: any ImageDataLoader, generation: Int) async throws -> Download {
		let source = Source(url: url, usableResponses: usableResponses)
		let caching = caching(for: url)
		runningGenerations.append(generation)
		defer { endDownload(of: generation) }
		do {
			let data = try await ResponseURLs.$current.withValue(source.responseURLs) {
				try await HTTPCaching.$current.withValue(caching) { try await loader.data(from: url) }
			}
			return Download(data: data, source: source)
		} catch {
			if canHaveResponse(error) {
				reject(source)
			}
			throw error
		}
	}

	func accept(_ download: Download) {
		download.source.usableResponses.set(true, for: download.source.url)
	}

	func reject(_ download: Download) {
		reject(download.source)
	}

	/// `URLCache` also stores error pages, so without this the next loads, also after a launch, would only read the same
	/// one.
	private func reject(_ source: Source) {
		source.usableResponses.set(false, for: source.url)
		for url in source.responseURLs.all.union([source.url]) {
			cache?.removeCachedResponse(for: URLRequest(url: url))
		}
	}

	private func canHaveResponse(_ error: any Error) -> Bool {
		switch error {
		case is CancellationError, ImageLoadingError.connectionFailed: false
		default: true
		}
	}

	private func caching(for url: URL) -> HTTPCaching {
		let isOldDownloadRunning = runningGenerations.contains { $0 != generation }
		return usableResponses.contains(url) && !isOldDownloadRunning ? .standard : .reload
	}

	/// `URLSession` stores a response before it delivers it, so one from before the last clear can be on disk again. A
	/// redirect can store it under any URL.
	private func endDownload(of downloadGeneration: Int) {
		if let index = runningGenerations.firstIndex(of: downloadGeneration) {
			runningGenerations.remove(at: index)
		}
		if downloadGeneration != generation {
			removeStoredResponses()
		}
	}

	private func removeStoredResponses() {
		usableResponses = UsableResponses(areUsableByDefault: false)
		cache?.removeAllCachedResponses()
	}
}
