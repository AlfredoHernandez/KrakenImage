//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

public struct URLSessionImageDataLoader: ImageDataLoader {
	private let session: URLSession
	private let uncachedSession: URLSession

	/// Keeps the downloaded data on disk for as long as its HTTP cache headers say.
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
		let (data, response) = try await fetch(url)
		if let url = response.url {
			ResponseURLs.current?.insert(url)
		}
		// URLSession still returns the response when the task is cancelled after it completes.
		try Task.checkCancellation()
		try validateStatusCode(of: response)
		guard !data.isEmpty else { throw ImageLoadingError.emptyData }
		return data
	}

	private func fetch(_ url: URL) async throws -> (Data, URLResponse) {
		var request = URLRequest(url: url)
		if HTTPCaching.current != .standard {
			request.cachePolicy = .reloadIgnoringLocalCacheData
		}
		let session = HTTPCaching.current == .off ? uncachedSession : session
		do {
			return try await session.data(for: request)
		} catch {
			// URLSession reports a cancelled task as a URLError.
			try Task.checkCancellation()
			throw ImageLoadingError.connectionFailed((error as? URLError)?.code ?? .unknown)
		}
	}

	private func validateStatusCode(of response: URLResponse) throws {
		guard let response = response as? HTTPURLResponse else { return }
		guard 200 ... 299 ~= response.statusCode else {
			throw ImageLoadingError.unexpectedStatusCode(response.statusCode)
		}
	}
}
