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

		try #require(await loader.wait(for: .cancelled(oldURL)))
		try #require(await loader.wait(for: .started(newURL)))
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
	func `A new loader does not restart a load in flight, and retry uses it`() async throws {
		let url = try anyURL()
		let newLoader = ImageDataLoaderSpy()
		let (sut, oldLoader, phases) = makeSUT(url: url)
		try #require(await oldLoader.wait(for: .started(url)))
		try #require(await phases.wait(for: .loading))

		sut.screen.loader = newLoader
		try #require(await phases.wait(for: .loading))
		oldLoader.complete(with: ImageLoadingError.emptyData)

		try #require(await phases.wait(for: .failure))
		#expect(newLoader.requestedURLs.isEmpty)
		phases.retry()
		try #require(await newLoader.wait(for: .started(url)))
		try newLoader.complete(with: TestImage.data())
		#expect(await phases.wait(for: .success))
		#expect(oldLoader.requestedURLs == [url])
	}

	@Test
	func `A new loader does not retry a failed image`() async throws {
		let url = try anyURL()
		let newLoaders = [ImageDataLoaderSpy(), ImageDataLoaderSpy()]
		let (sut, oldLoader, phases) = makeSUT(url: url)
		try #require(await oldLoader.wait(for: .started(url)))
		oldLoader.complete(with: ImageLoadingError.emptyData)
		try #require(await phases.wait(for: .failure))

		// The second change shows the failure again only if the first one started no load.
		for newLoader in newLoaders {
			sut.screen.loader = newLoader
			try #require(await phases.wait(for: .failure))
		}

		#expect(newLoaders.map(\.requestedURLs) == [[], []])
	}

	@Test
	func `Loads when the content is empty until the image arrives`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: loader) { url in
			RemoteImage(url: url) { phase in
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
		let sut = HostedScreen(url: url, loader: loader) { url in
			RemoteImage(url: url) { phase in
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
		let sut = HostedView {
			RemoteImage(url: url, label: label.map { Text(verbatim: $0) }) { phase in
				phases.record(phase).accessibilityHidden(true)
				if case let .success(image) = phase {
					image
				}
			}
			.imageDataLoader(loader)
		}
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data())

		try #require(await phases.wait(for: .success))

		#expect(sut.accessibilityElements == expected)
	}

	@Test
	func `The image of the default content has the label`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let sut = HostedView {
			RemoteImage(url: url, label: Text(verbatim: "Cat")).imageDataLoader(loader)
		}
		try #require(await loader.wait(for: .started(url)))

		try loader.complete(with: TestImage.data())

		#expect(await sut.waitForAccessibilityElement(labeled: "Cat"))
	}

	@Test
	func `The failure of the default content has the label`() async throws {
		let url = try anyURL()
		let loader = ImageDataLoaderSpy()
		let sut = HostedView {
			RemoteImage(url: url, label: Text(verbatim: "Cat"))
				.imageDataLoader(loader)
				.environment(\.locale, Locale(identifier: "en"))
		}
		try #require(await loader.wait(for: .started(url)))

		loader.complete(with: ImageLoadingError.emptyData)

		#expect(await sut.waitForAccessibilityElement(labeled: "Cat: image not loaded, try again"))
	}

	private func makeSUT(url: URL?) -> (sut: HostedScreen, loader: ImageDataLoaderSpy, phases: PhaseRecorder) {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: loader) { url in
			RemoteImage(url: url) { phase in phases.record(phase) }
		}
		return (sut, loader, phases)
	}

	private func anyURL(_ name: String = "any") throws -> URL {
		try #require(URL(string: "https://example.com/\(name).png"))
	}
}

@MainActor
private final class PhaseRecorder {
	enum Name: Equatable {
		case empty
		case loading
		case success
		case failure
	}

	private let names: AsyncStream<Name>
	private let namesContinuation: AsyncStream<Name>.Continuation
	private(set) var retry: @MainActor () -> Void = {}

	init() {
		(names, namesContinuation) = AsyncStream.makeStream()
	}

	func record(_ phase: RemoteImagePhase) -> Text {
		switch phase {
		case .empty: namesContinuation.yield(.empty)
		case .loading: namesContinuation.yield(.loading)
		case .success: namesContinuation.yield(.success)
		case let .failure(_, retry):
			self.retry = retry
			namesContinuation.yield(.failure)
		}
		return Text(verbatim: "Phase")
	}

	func wait(for expected: Name) async -> Bool {
		for await name in names where name == expected {
			return true
		}
		return false
	}
}

@MainActor
@Observable
private final class Screen {
	var url: URL?
	var loader: any ImageDataLoader
	var isShown = true

	init(url: URL?, loader: any ImageDataLoader) {
		self.url = url
		self.loader = loader
	}
}

@MainActor
private final class HostedScreen {
	let screen: Screen
	private let view: HostedView

	init(url: URL?, loader: any ImageDataLoader, @ViewBuilder content: @escaping (URL?) -> some View) {
		let screen = Screen(url: url, loader: loader)
		self.screen = screen
		view = HostedView { ScreenView(screen: screen, content: content) }
	}
}

private struct ScreenView<Content: View>: View {
	let screen: Screen
	@ViewBuilder let content: (URL?) -> Content

	var body: some View {
		if screen.isShown {
			content(screen.url).imageDataLoader(screen.loader)
		}
	}
}
#endif
