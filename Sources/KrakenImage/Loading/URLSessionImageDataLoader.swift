//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

public struct URLSessionImageDataLoader: ImageDataLoader {
	let session: URLSession
	let uncachedSession: URLSession

	/// Keeps the downloaded data on disk for as long as its HTTP cache headers say. `ImageCache.diskLifetime` can change it
	/// for the images that load through `RemoteImage` or `ImageCache`, but not for a direct call to `data(from:)`.
	public init() {
		self.init(session: .images, uncachedSession: .uncachedImages)
	}

	/// The session decides what it stores. `ImageCache` does not clear it.
	public init(session: URLSession) {
		self.init(session: session, uncachedSession: session)
	}

	init(session: URLSession, uncachedSession: URLSession) {
		self.session = session
		self.uncachedSession = uncachedSession
	}

	/// Throws `ImageLoadingError`, or `CancellationError` when the calling task is cancelled.
	///
	/// Only HTTP responses have a status code to check, so a file URL succeeds if the file has data.
	public func data(from url: URL) async throws -> Data {
		if let lifetime = DiskLifetime.current, session.configuration.urlCache === lifetime.cache {
			return try await data(from: url, keptFor: lifetime)
		}
		var request = URLRequest(url: url)
		if HTTPCaching.current != .standard {
			request.cachePolicy = .reloadIgnoringLocalCacheData
		}
		let (data, response) = try await fetch(request, with: HTTPCaching.current == .off ? uncachedSession : session)
		return try validData(data, from: response)
	}

	/// Never uses the session with the cache, because its own response can replace the dated one on disk.
	private func data(from url: URL, keptFor lifetime: DiskLifetime) async throws -> Data {
		try Task.checkCancellation()
		ResponseURLs.current?.insert(url)
		let file = HTTPCaching.current == .standard ? lifetime.file(for: url) : nil
		if let file, file.isYoung {
			return file.data
		}
		let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
		var (data, response) = try await fetch(file?.conditional(request) ?? request, with: uncachedSession)
		if let file, (response as? HTTPURLResponse)?.statusCode == 304 {
			if response.url == file.responseURL {
				lifetime.renew(file, for: url)
				return file.data
			}
			// The redirect goes to another image now, which can have the same tag or an older date.
			(data, response) = try await fetch(request, with: uncachedSession)
		}
		let validData = try validData(data, from: response)
		lifetime.store(validData, from: response, for: url)
		return validData
	}

	private func fetch(_ request: URLRequest, with session: URLSession) async throws -> (Data, URLResponse) {
		do {
			let (data, response) = try await session.data(for: request)
			if let url = response.url {
				ResponseURLs.current?.insert(url)
			}
			// URLSession still returns the response when the task is cancelled after it completes.
			try Task.checkCancellation()
			return (data, response)
		} catch {
			// URLSession reports a cancelled task as a URLError.
			try Task.checkCancellation()
			throw ImageLoadingError.connectionFailed((error as? URLError)?.code ?? .unknown)
		}
	}

	private func validData(_ data: Data, from response: URLResponse) throws -> Data {
		if let response = response as? HTTPURLResponse, !(200 ... 299 ~= response.statusCode) {
			throw ImageLoadingError.unexpectedStatusCode(response.statusCode)
		}
		guard !data.isEmpty else { throw ImageLoadingError.emptyData }
		return data
	}
}
