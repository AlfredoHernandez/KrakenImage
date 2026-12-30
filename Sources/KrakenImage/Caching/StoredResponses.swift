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

	@MainActor
	fileprivate final class Source {
		let key: ImageKey
		let generation: Int
		let responseURLs = ResponseURLs()
		let usableResponses: UsableResponses
		/// Its response cannot make the one on disk usable again.
		var isOutdated = false

		var url: URL {
			key.request.url
		}

		init(key: ImageKey, generation: Int, usableResponses: UsableResponses) {
			self.key = key
			self.generation = generation
			self.usableResponses = usableResponses
		}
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

	/// `URLCache` ignores a smaller capacity, except zero, and keeps the old one.
	private static let smallestLimit = 5 * 1024 * 1024

	let cache: URLCache?
	/// In bytes.
	var limit: Int {
		get { cache?.diskCapacity ?? 0 }
		set {
			// With no capacity, `URLCache` stops reading its files but does not delete them.
			if newValue == 0 {
				removeAll()
			}
			cache?.diskCapacity = newValue == 0 ? 0 : max(newValue, Self.smallestLimit)
		}
	}

	var lifetime: Duration?

	/// How many times the cache was cleared.
	private var generation = 0
	private var runningSources = [Source]()
	/// Also has the ones whose image decodes now.
	private let sources = NSHashTable<Source>.weakObjects()
	/// The removed images that did not load again yet. A loader can ask for another URL, so the response of one loader
	/// says nothing about the response of another.
	private var removedKeys = Set<ImageKey>()
	private var usableResponses = UsableResponses(areUsableByDefault: true)
	private let now: @Sendable () -> Date

	init(cache: URLCache?, now: @escaping @Sendable () -> Date) {
		self.cache = cache
		self.now = now
	}

	func removeAll() {
		generation += 1
		removeStoredResponses()
	}

	func removeResponse(for key: ImageKey) {
		let url = key.request.url
		for source in sources.allObjects where source.url == url {
			source.isOutdated = true
		}
		removedKeys.insert(key)
		usableResponses.set(false, for: url)
		cache?.removeCachedResponse(for: URLRequest(url: url))
	}

	func download(_ key: ImageKey) async throws -> Download {
		let source = Source(key: key, generation: generation, usableResponses: usableResponses)
		let caching = caching(for: key)
		sources.add(source)
		runningSources.append(source)
		defer { endDownload(from: source) }
		do {
			let data = try await ResponseURLs.$current.withValue(source.responseURLs) {
				try await DiskLifetime.$current.withValue(diskLifetime) {
					try await HTTPCaching.$current.withValue(caching) { try await key.loader.data(from: source.url) }
				}
			}
			return Download(data: data, source: source)
		} catch {
			if canHaveBadResponse(error) {
				reject(source)
			}
			throw error
		}
	}

	func accept(_ download: Download) {
		let source = download.source
		guard !source.isOutdated else { return }
		removedKeys.remove(source.key)
		source.usableResponses.set(true, for: source.url)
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

	/// A file that is too large for one loader can be right for another one with the same files on disk.
	private func canHaveBadResponse(_ error: any Error) -> Bool {
		switch error {
		case is CancellationError, ImageLoadingError.connectionFailed, ImageLoadingError.tooManyBytes: false
		default: true
		}
	}

	private var diskLifetime: DiskLifetime? {
		guard let cache, let lifetime else { return nil }
		return DiskLifetime(duration: lifetime, cache: cache, now: now)
	}

	private func caching(for key: ImageKey) -> HTTPCaching {
		let url = key.request.url
		let isOldDownloadRunning = runningSources.contains { $0.generation != generation || ($0.url == url && $0.isOutdated) }
		let isUsable = usableResponses.contains(url) && !removedKeys.contains(key)
		return isUsable && !isOldDownloadRunning ? .standard : .reload
	}

	/// `URLSession` stores a response before it delivers it, so one from before the last clear or removal can be on disk
	/// again. A redirect can store it under any URL, and a load that fails does not say which one.
	private func endDownload(from source: Source) {
		runningSources.removeAll { $0 === source }
		if source.generation != generation {
			removeStoredResponses()
		} else if source.isOutdated {
			reject(source)
			outdateFinishedDownloads(of: source.url)
		}
	}

	/// Their response can be the one that was just removed, so the next load must not look for it.
	private func outdateFinishedDownloads(of url: URL) {
		for source in sources.allObjects where source.url == url && !runningSources.contains(where: { $0 === source }) {
			source.isOutdated = true
		}
	}

	private func removeStoredResponses() {
		removedKeys.removeAll()
		usableResponses = UsableResponses(areUsableByDefault: false)
		cache?.removeAllCachedResponses()
	}
}
