//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import AppKit
import SwiftUI
import Testing

@MainActor
struct DefaultRemoteImageContentTests {
	@Test(arguments: [CGSize(width: 16, height: 16), CGSize(width: 44, height: 44), CGSize(width: 300, height: 60), CGSize(width: 300, height: 300)])
	func `Retries when the failure is clicked anywhere inside its space`(size: CGSize) throws {
		for point in [CGPoint(x: size.width / 2, y: size.height / 2), CGPoint(x: 2, y: 2)] {
			var retries = 0
			let sut = HostedView(size: size) {
				makeSUT(phase: .failure(ImageLoadingError.emptyData, retry: { retries += 1 }))
			}

			try sut.click(at: point)

			#expect(retries == 1)
		}
	}

	@Test(arguments: [
		(ContentMode.fit, CGSize(width: 200, height: 100)),
		(.fill, CGSize(width: 200, height: 200)),
	])
	func `Takes the space that the content mode asks for`(contentMode: ContentMode, expected: CGSize) throws {
		let sut = try makeSUT(phase: .success(wideImage()), contentMode: contentMode)

		#expect(NSHostingController(rootView: sut).sizeThatFits(in: CGSize(width: 200, height: 200)) == expected)
	}

	private func makeSUT(phase: RemoteImagePhase, contentMode: ContentMode = .fit) -> DefaultRemoteImageContent {
		DefaultRemoteImageContent(phase: phase, contentMode: contentMode, label: nil)
	}

	private func wideImage() throws -> Image {
		try Image(nsImage: #require(NSImage(data: TestImage.data(width: 40, height: 20))))
	}
}
#endif
