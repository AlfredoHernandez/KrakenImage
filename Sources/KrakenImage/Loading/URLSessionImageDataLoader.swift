//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

public struct URLSessionImageDataLoader: ImageDataLoader {
	private let session: URLSession

	public init(session: URLSession = .shared) {
		self.session = session
	}

	/// Throws `ImageLoadingError`, or `CancellationError` when the calling task is cancelled.
	///
	/// Only HTTP responses have a status code to check, so a file URL succeeds if the file has data.
	public func data(from url: URL) async throws -> Data {
		let (data, response) = try await fetch(url)
		// URLSession still returns the response when the task is cancelled after it completes.
		try Task.checkCancellation()
		try validateStatusCode(of: response)
		guard !data.isEmpty else { throw ImageLoadingError.emptyData }
		return data
	}

	private func fetch(_ url: URL) async throws -> (Data, URLResponse) {
		do {
			return try await session.data(from: url)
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
