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
		let id = UUID()
		let url: URL
		let generation: Int
		let removal: Int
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
	private var generation = 0
	/// How many times the response of each URL was removed on its own.
	private var removals = [URL: Int]()
	private var runningSources = [Source]()
	private var usableResponses = UsableResponses(areUsableByDefault: true)

	init(cache: URLCache?) {
		self.cache = cache
	}

	func removeAll() {
		generation += 1
		removeStoredResponses()
	}

	func removeResponse(for url: URL) {
		removals[url, default: 0] += 1
		usableResponses.set(false, for: url)
		cache?.removeCachedResponse(for: URLRequest(url: url))
	}

	func download(_ url: URL, with loader: any ImageDataLoader) async throws -> Download {
		let source = Source(url: url, generation: generation, removal: removals[url, default: 0], usableResponses: usableResponses)
		let caching = caching(for: url)
		runningSources.append(source)
		defer { endDownload(from: source) }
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
		guard !wasRemoved(download.source) else { return }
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
		let isOldDownloadRunning = runningSources.contains { $0.generation != generation || ($0.url == url && wasRemoved($0)) }
		return usableResponses.contains(url) && !isOldDownloadRunning ? .standard : .reload
	}

	private func wasRemoved(_ source: Source) -> Bool {
		removals[source.url, default: 0] != source.removal
	}

	/// `URLSession` stores a response before it delivers it, so one from before the last clear or removal can be on disk
	/// again. A redirect can store it under any URL, and a load that fails does not say which one.
	private func endDownload(from source: Source) {
		runningSources.removeAll { $0.id == source.id }
		if source.generation != generation {
			removeStoredResponses()
		} else if wasRemoved(source) {
			reject(source)
		}
	}

	private func removeStoredResponses() {
		usableResponses = UsableResponses(areUsableByDefault: false)
		cache?.removeAllCachedResponses()
	}
}
