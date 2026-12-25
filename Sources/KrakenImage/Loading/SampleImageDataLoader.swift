//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Gives the same result for every URL and never uses the network, for previews and tests of your own views.
///
/// ```swift
/// #Preview {
///     CoverView(url: URL(string: "https://example.com/cover.jpg"))
///         .imageDataLoader(SampleImageDataLoader.image)
/// }
/// ```
public struct SampleImageDataLoader: ImageDataLoader {
	private enum Result {
		case image
		case failure
		case loading
	}

	/// A landscape of 600 x 400 pixels.
	public static let image = SampleImageDataLoader(result: .image)
	/// Throws the `ImageLoadingError` of a device without a connection.
	public static let failure = SampleImageDataLoader(result: .failure)
	/// Never ends, unless its task is cancelled.
	public static let loading = SampleImageDataLoader(result: .loading)

	private let result: Result

	public func data(from _: URL) async throws -> Data {
		switch result {
		case .image: try Self.landscape()
		case .failure: throw ImageLoadingError.connectionFailed(.notConnectedToInternet)
		case .loading: try await Self.waitForCancellation()
		}
	}

	private static func waitForCancellation() async throws -> Data {
		let (stream, continuation) = AsyncStream.makeStream(of: Void.self)
		for await _ in stream {}
		withExtendedLifetime(continuation) {}
		throw CancellationError()
	}

	private static func landscape() throws -> Data {
		let size = CGSize(width: 600, height: 400)
		let context = CGContext(
			data: nil,
			width: Int(size.width),
			height: Int(size.height),
			bitsPerComponent: 8,
			bytesPerRow: 0,
			space: CGColorSpaceCreateDeviceRGB(),
			bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
		)
		guard let context else { throw ImageLoadingError.invalidImageData }

		context.setFillColor(CGColor(red: 0.45, green: 0.75, blue: 0.95, alpha: 1))
		context.fill(CGRect(origin: .zero, size: size))
		context.setFillColor(CGColor(red: 1, green: 0.85, blue: 0.35, alpha: 1))
		context.fillEllipse(in: CGRect(x: 420, y: 250, width: 100, height: 100))
		context.setFillColor(CGColor(red: 0.2, green: 0.55, blue: 0.4, alpha: 1))
		context.fillEllipse(in: CGRect(x: -150, y: -250, width: 600, height: 440))
		context.setFillColor(CGColor(red: 0.12, green: 0.42, blue: 0.33, alpha: 1))
		context.fillEllipse(in: CGRect(x: 200, y: -300, width: 620, height: 440))
		return try png(of: context.makeImage())
	}

	private static func png(of image: CGImage?) throws -> Data {
		let data = NSMutableData()
		guard let image, let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
			throw ImageLoadingError.invalidImageData
		}
		CGImageDestinationAddImage(destination, image, nil)
		guard CGImageDestinationFinalize(destination) else { throw ImageLoadingError.invalidImageData }
		return data as Data
	}
}
