//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RemoteImageAutomaticSizeTests {
	private let url = URL(filePath: "/any")

	@Test(arguments: [
		(viewSize: CGSize(width: 100, height: 50), displayScale: 1, expected: PixelSize(width: 128, height: 64)),
		(viewSize: CGSize(width: 100, height: 50), displayScale: 2, expected: PixelSize(width: 256, height: 128)),
	] as [(viewSize: CGSize, displayScale: CGFloat, expected: PixelSize)])
	func `Decodes only the pixels that its view needs`(viewSize: CGSize, displayScale: CGFloat, expected: PixelSize) async throws {
		let (sut, loader, _) = makeSUT(viewSize: viewSize, displayScale: displayScale)
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))

		let image = cachedImage(in: sut, covering: expected)
		#expect(image.map { PixelSize(width: $0.width, height: $0.height) } == expected)
		#expect(cachedImage(in: sut, covering: nil) == nil)
	}

	@Test
	func `Loads again when its view gets much bigger and keeps the image until then`() async throws {
		let (sut, loader, view) = makeSUT(viewSize: CGSize(width: 100, height: 50))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))

		view.size = CGSize(width: 180, height: 90)

		try #require(await loader.wait(for: .started(url)))
		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		try loader.complete(at: 1, with: TestImage.data(width: 800, height: 400))
	}

	@Test
	func `Does not load again when its view gets a little bigger or smaller`() async throws {
		let (sut, loader, view) = makeSUT(viewSize: CGSize(width: 100, height: 50))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))

		for size in [CGSize(width: 120, height: 60), CGSize(width: 20, height: 10), .zero, CGSize(width: 100, height: 50)] {
			view.size = size
			sut.view.layOut()
			await Task.yield()
		}

		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Shows a cached image at once`() async throws {
		let (sut, loader, _) = makeSUT(viewSize: CGSize(width: 100, height: 50))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))
		sut.screen.isShown = false
		sut.view.layOut()

		sut.screen.isShown = true

		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Shows an image that a larger view loaded, with no request`() async throws {
		let (sut, loader, view) = makeSUT(viewSize: CGSize(width: 180, height: 90))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))
		sut.screen.isShown = false
		sut.view.layOut()

		view.size = CGSize(width: 50, height: 25)
		sut.screen.isShown = true

		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		await Task.yield()
		#expect(loader.requestedURLs == [url])
	}

	@Test
	func `Shows an image that a smaller view loaded until the larger one arrives, also when that load fails`() async throws {
		let (sut, loader, view) = makeSUT(viewSize: CGSize(width: 50, height: 25))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))
		sut.screen.isShown = false
		sut.view.layOut()

		view.size = CGSize(width: 180, height: 90)
		sut.screen.isShown = true

		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		try #require(await loader.wait(for: .started(url)))
		loader.complete(at: 1, with: ImageLoadingError.emptyData)
		await layOut(sut, times: 20)
		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
	}

	@Test
	func `Does not load again when the retry button changes the size of the view`() async throws {
		let loader = ImageDataLoaderSpy()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			ScrollView(.horizontal) { RemoteImage(url: screen.url) }
				.environment(\.locale, Locale(identifier: "en"))
		}
		try #require(await loader.wait(for: .started(url)))

		loader.complete(with: ImageLoadingError.emptyData)
		await layOut(sut, times: 100)

		#expect(loader.requestedURLs == [url])
	}

	@Test(arguments: [false, true])
	func `Keeps the image when the target size goes away`(isCacheDisabled: Bool) async throws {
		let loader = ImageDataLoaderSpy()
		let sut = HostedScreen(url: url, targetSize: CGSize(width: 100, height: 50), loader: loader) { screen in
			RemoteImage(url: screen.url, targetSize: screen.targetSize, label: Text(verbatim: "Cat"))
				.frame(width: 100, height: 50)
				.imageCacheDisabled(isCacheDisabled)
		}
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 100, height: 50))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))

		sut.screen.targetSize = nil

		for _ in 0 ..< 20 {
			await layOut(sut, times: 1)
			#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		}
	}

	@Test
	func `Takes the size of the whole image in points when nothing limits its view`() async throws {
		let loader = ImageDataLoaderSpy()
		let view = ViewSize(size: .zero)
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url, label: Text(verbatim: "Cat"))
				.onGeometryChange(for: CGSize.self) { $0.size } action: { view.size = $0 }
				.fixedSize()
		}
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data(width: 800, height: 400))
		try #require(await loader.wait(for: .started(url)))

		#expect(view.size == CGSize(width: 800, height: 400))
		try loader.complete(at: 1, with: TestImage.data(width: 800, height: 400))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Does not load in a view without a size`() async throws {
		let (sut, loader, view) = makeSUT(viewSize: .zero)
		sut.view.layOut()
		await Task.yield()
		try #require(loader.requestedURLs.isEmpty)

		view.size = CGSize(width: 100, height: 50)

		#expect(await loader.wait(for: .started(url)))
		loader.complete(with: CancellationError())
	}

	private func makeSUT(viewSize: CGSize, displayScale: CGFloat = 1) -> (sut: HostedScreen, loader: ImageDataLoaderSpy, view: ViewSize) {
		let loader = ImageDataLoaderSpy()
		let view = ViewSize(size: viewSize)
		let sut = HostedScreen(url: url, displayScale: displayScale, loader: loader) { screen in
			RemoteImage(url: screen.url, label: Text(verbatim: "Cat"))
				.frame(width: view.size.width, height: view.size.height)
				.environment(\.locale, Locale(identifier: "en"))
		}
		return (sut, loader, view)
	}

	private func layOut(_ sut: HostedScreen, times: Int) async {
		for _ in 0 ..< times {
			sut.view.layOut()
			await Task.yield()
		}
	}

	private func cachedImage(in sut: HostedScreen, covering targetSize: PixelSize?) -> DecodedImage? {
		ImagePipeline(loader: sut.screen.loader, cache: sut.screen.cache).cachedImage(for: ImageRequest(url: url, targetSize: targetSize))
	}
}

@MainActor
@Observable
private final class ViewSize {
	var size: CGSize

	init(size: CGSize) {
		self.size = size
	}
}
#endif
