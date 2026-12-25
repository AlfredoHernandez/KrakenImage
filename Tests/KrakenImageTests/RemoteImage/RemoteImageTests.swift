//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
import KrakenImage
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RemoteImageTests {
	@Test
	func `Shows loading and then the image with the loader of the environment`() async throws {
		let (sut, loader, phases) = try makeSUT(url: anyURL())

		try #require(await loader.wait(for: .started(anyURL())))
		#expect(await phases.wait(for: .loading))
		try loader.complete(with: TestImage.data())

		#expect(await phases.wait(for: .success))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Is empty and requests nothing without a URL`() async {
		let (sut, loader, phases) = makeSUT(url: nil)

		#expect(await phases.wait(for: .empty))
		#expect(loader.requestedURLs.isEmpty)
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Shows the failure and loads again when the content retries`() async throws {
		let url = try anyURL()
		let (sut, loader, phases) = makeSUT(url: url)
		try #require(await loader.wait(for: .started(url)))
		loader.complete(with: ImageLoadingError.emptyData)
		#expect(await phases.wait(for: .failure))

		phases.retry()

		#expect(await phases.wait(for: .loading))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: TestImage.data())
		#expect(await phases.wait(for: .success))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Cancels the old load and starts a new one when the URL changes`() async throws {
		let (oldURL, newURL) = try (anyURL("old"), anyURL("new"))
		let (sut, loader, phases) = makeSUT(url: oldURL)
		try #require(await loader.wait(for: .started(oldURL)))

		sut.screen.url = newURL

		try #require(await loader.wait(forAll: [.cancelled(oldURL), .started(newURL)]))
		loader.complete(at: 0, with: CancellationError())
		try loader.complete(at: 1, with: TestImage.data())
		#expect(await phases.wait(for: .success))
	}

	@Test
	func `Cancels the load when the view goes away`() async throws {
		let url = try anyURL()
		let (sut, loader, _) = makeSUT(url: url)
		try #require(await loader.wait(for: .started(url)))

		sut.screen.isShown = false

		try #require(await loader.wait(for: .cancelled(url)))
		loader.complete(with: CancellationError())
	}

	@Test
	func `A different loader restarts a load in flight`() async throws {
		let url = try anyURL()
		let newLoader = ImageDataLoaderSpy()
		let (sut, oldLoader, phases) = makeSUT(url: url)
		try #require(await oldLoader.wait(for: .started(url)))

		sut.screen.loader = newLoader

		try #require(await oldLoader.wait(for: .cancelled(url)))
		try #require(await newLoader.wait(for: .started(url)))
		try oldLoader.complete(with: TestImage.data(width: 40))
		try newLoader.complete(with: TestImage.data(width: 60))
		try #require(await phases.wait(for: .success))
		#expect(phases.imageSize?.width == 60)
	}

	@Test
	func `A different loader tries a failed image again`() async throws {
		let url = try anyURL()
		let newLoader = ImageDataLoaderSpy()
		let (sut, oldLoader, phases) = makeSUT(url: url)
		try #require(await oldLoader.wait(for: .started(url)))
		oldLoader.complete(with: ImageLoadingError.emptyData)
		try #require(await phases.wait(for: .failure))

		sut.screen.loader = newLoader

		try #require(await newLoader.wait(for: .started(url)))
		try newLoader.complete(with: TestImage.data())
		#expect(await phases.wait(for: .success))
	}

	@Test
	func `A different loader keeps an image that shows`() async throws {
		let url = try anyURL()
		let newLoaders = [ImageDataLoaderSpy(), ImageDataLoaderSpy()]
		let (sut, oldLoader, phases) = makeSUT(url: url)
		try #require(await oldLoader.wait(for: .started(url)))
		try oldLoader.complete(with: TestImage.data())
		try #require(await phases.wait(for: .success))
		let earlierPhases = phases.recordedNames.count

		// A load of the first loader would start before the phase that the second one records.
		for newLoader in newLoaders {
			sut.screen.loader = newLoader
			try #require(await phases.wait(for: .success))
		}

		#expect(phases.recordedNames.dropFirst(earlierPhases).allSatisfy { $0 == .success })
		#expect(newLoaders[0].requestedURLs.isEmpty)
	}

	@Test
	func `An equal loader restarts nothing`() async throws {
		let url = try anyURL()
		let spy = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: ImageDataLoaderWrapper(loader: spy)) { screen in
			RemoteImage(url: screen.url) { phases.record($0) }.imageCacheDisabled()
		}
		try #require(await spy.wait(for: .started(url)))
		let earlierPhases = phases.recordedNames.count

		sut.screen.loader = ImageDataLoaderWrapper(loader: spy)
		// SwiftUI skips the update of a view whose environment stays equal.
		sut.screen.displayScale = 2
		sut.view.layOut()
		try #require(phases.recordedNames.count > earlierPhases)
		try spy.complete(with: TestImage.data())

		#expect(await phases.wait(for: .success))
		#expect(spy.requestedURLs == [url])
	}

	@Test
	func `Loads when the content is empty until the image arrives`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url) { phase in
				if case .success = phase {
					phases.record(phase)
				}
			}
		}

		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data())

		#expect(await phases.wait(for: .success))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `Loads once when the content has several views`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url) { phase in
				Text(verbatim: "First")
				phases.record(phase)
			}
		}

		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data())
		#expect(await phases.wait(for: .success))

		#expect(loader.requestedURLs == [url])
		withExtendedLifetime(sut) {}
	}

	@Test(arguments: [(label: "Cat", expected: [HostedView.AccessibilityElement(role: .image, label: "Cat")]), (label: nil, expected: [])])
	func `The image of custom content has the label or is decorative`(label: String?, expected: [HostedView.AccessibilityElement]) async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url, label: label.map { Text(verbatim: $0) }) { phase in
				phases.record(phase).accessibilityHidden(true)
				if case let .success(image) = phase {
					image
				}
			}
		}
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data())

		try #require(await phases.wait(for: .success))

		#expect(sut.view.accessibilityElements == expected)
	}

	@Test
	func `The image of the default content has the label`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url, label: Text(verbatim: "Cat"))
		}
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data())

		#expect(await sut.view.waitForAccessibilityElement(labeled: "Cat"))
	}

	@Test
	func `The failure of the default content has the label`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url, label: Text(verbatim: "Cat"))
				.environment(\.locale, Locale(identifier: "en"))
		}
		try #require(await loader.wait(for: .started(url)))

		loader.complete(with: ImageLoadingError.emptyData)

		#expect(await sut.view.waitForAccessibilityElement(labeled: "Cat: image not loaded, try again"))
	}

	@Test(arguments: [1, 3] as [CGFloat])
	func `The image covers the target size in points at each display scale`(displayScale: CGFloat) async throws {
		let url = try anyURL()
		let (sut, loader, phases) = makeSUT(url: url, targetSize: CGSize(width: 10, height: 10), displayScale: displayScale)
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data(width: 400, height: 200))

		try #require(await phases.wait(for: .success))
		#expect(phases.imageSize == CGSize(width: 20, height: 10))
		withExtendedLifetime(sut) {}
	}

	@Test(arguments: [nil, .zero, CGSize(width: -10, height: 10), CGSize(width: CGFloat.infinity, height: 10)] as [CGSize?])
	func `The image has a point for each pixel without a valid target size`(targetSize: CGSize?) async throws {
		let url = try anyURL()
		let (sut, loader, phases) = makeSUT(url: url, targetSize: targetSize, displayScale: 3)
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data(width: 400, height: 200))

		try #require(await phases.wait(for: .success))
		#expect(phases.imageSize == CGSize(width: 400, height: 200))
		withExtendedLifetime(sut) {}
	}

	@Test(arguments: [
		(targetSide: 20, displayScale: 1, expected: CGSize(width: 40, height: 20)),
		(targetSide: 10, displayScale: 3, expected: CGSize(width: 20, height: 10)),
	] as [(targetSide: CGFloat, displayScale: CGFloat, expected: CGSize)])
	func `Keeps the image while it loads again for more pixels`(targetSide: CGFloat, displayScale: CGFloat, expected: CGSize) async throws {
		let url = try anyURL()
		let (sut, loader, phases) = makeSUT(url: url, targetSize: CGSize(width: 10, height: 10))
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 400, height: 200))
		try #require(await phases.wait(for: .success))
		let earlierPhases = phases.recordedNames.count

		sut.screen.targetSize = CGSize(width: targetSide, height: targetSide)
		sut.screen.displayScale = displayScale

		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: TestImage.data(width: 400, height: 200))
		#expect(await phases.waitForImage(of: expected))
		#expect(phases.recordedNames.dropFirst(earlierPhases).allSatisfy { $0 == .success })
	}

	@Test
	func `Loads again when the target size changes after a failure`() async throws {
		let url = try anyURL()
		let (sut, loader, phases) = makeSUT(url: url, targetSize: CGSize(width: 10, height: 10))
		try #require(await loader.wait(for: .started(url)))
		loader.complete(with: ImageLoadingError.emptyData)
		try #require(await phases.wait(for: .failure))

		sut.screen.targetSize = CGSize(width: 20, height: 20)

		try #require(await loader.wait(for: .started(url)))
		#expect(await phases.wait(for: .loading))
		try loader.complete(at: 1, with: TestImage.data(width: 400, height: 200))
		try #require(await phases.wait(for: .success))
		#expect(phases.imageSize == CGSize(width: 40, height: 20))
	}

	@Test
	func `The default content loads again for a bigger target size`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let sut = HostedScreen(url: url, targetSize: CGSize(width: 10, height: 10), loader: loader) { screen in
			RemoteImage(url: screen.url, targetSize: screen.targetSize, label: Text(verbatim: "Cat"))
		}
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data(width: 400, height: 200))
		try #require(await sut.view.waitForAccessibilityElement(labeled: "Cat"))

		sut.screen.targetSize = CGSize(width: 20, height: 20)

		try #require(await loader.wait(for: .started(url)))
		#expect(sut.view.accessibilityElements == [.init(role: .image, label: "Cat")])
		try loader.complete(at: 1, with: TestImage.data())
	}

	private func makeSUT(
		url: URL?,
		targetSize: CGSize? = nil,
		displayScale: CGFloat = 1,
	) -> (sut: HostedScreen, loader: ImageDataLoaderSpy, phases: PhaseRecorder) {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, targetSize: targetSize, displayScale: displayScale, loader: loader) { screen in
			RemoteImage(url: screen.url, targetSize: screen.targetSize) { phase in phases.record(phase) }
		}
		return (sut, loader, phases)
	}

	private func anyURL(_ name: String = "any") throws -> URL {
		try #require(URL(string: "https://example.com/\(name).png"))
	}
}

private struct ImageDataLoaderWrapper: ImageDataLoader {
	let loader: ImageDataLoaderSpy

	func data(from url: URL) async throws -> Data {
		try await loader.data(from: url)
	}
}
#endif
