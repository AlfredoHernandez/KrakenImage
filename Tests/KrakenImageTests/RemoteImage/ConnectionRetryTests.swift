//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import SwiftUI
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ConnectionRetryTests {
	private let url = URL(filePath: "/any")

	@Test(arguments: [
		ImageLoadingError.connectionFailed(.notConnectedToInternet),
		ImageLoadingError.connectionFailed(.timedOut),
		URLError(.networkConnectionLost),
	] as [any Error])
	func `Tries again when the connection returns`(error: any Error) async throws {
		let sut = try await makeSUT(failingWith: error)

		await sut.retryWhenConnectionReturns(ConnectionMonitorStub(statuses: [false, false, true]).connectionStatuses())

		#expect(sut.attempt == 1)
	}

	@Test
	func `Tries again when the connection is lost after the failure and returns`() async throws {
		let sut = try await makeSUT(failingWith: ImageLoadingError.connectionFailed(.timedOut))

		await sut.retryWhenConnectionReturns(ConnectionMonitorStub(statuses: [true, false, true]).connectionStatuses())

		#expect(sut.attempt == 1)
	}

	@Test
	func `Does not try again when its task is cancelled`() async throws {
		let sut = try await makeSUT(failingWith: ImageLoadingError.connectionFailed(.notConnectedToInternet))

		let waiting = await startWaiting {
			withUnsafeCurrentTask { $0?.cancel() }
			await sut.retryWhenConnectionReturns(ConnectionMonitorStub(statuses: [false, true]).connectionStatuses())
		}
		try await waiting.value

		#expect(sut.attempt == 0)
	}

	@Test(arguments: [[true], [true, true], [false], [true, false]])
	func `Does not try again without a connection that was lost and returned`(statuses: [Bool]) async throws {
		let sut = try await makeSUT(failingWith: ImageLoadingError.connectionFailed(.notConnectedToInternet))

		await sut.retryWhenConnectionReturns(ConnectionMonitorStub(statuses: statuses).connectionStatuses())

		#expect(sut.attempt == 0)
	}

	@Test(arguments: [
		ImageLoadingError.unexpectedStatusCode(404),
		ImageLoadingError.invalidImageData,
		ImageLoadingError.connectionFailed(.fileDoesNotExist),
		URLError(.badServerResponse),
	] as [any Error])
	func `Does not try again after a failure that is not of the connection`(error: any Error) async throws {
		let sut = try await makeSUT(failingWith: error)

		await sut.retryWhenConnectionReturns(ConnectionMonitorStub(statuses: [false, true]).connectionStatuses())

		#expect(sut.attempt == 0)
	}

	#if canImport(AppKit)
	@Test
	func `A view loads its image again when the connection returns`() async throws {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let sut = HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url) { phase in phases.record(phase) }
				.environment(\.connectionMonitor, ConnectionMonitorStub(statuses: [false, true]))
		}
		try #require(await loader.wait(for: .started(url)))

		loader.complete(with: ImageLoadingError.connectionFailed(.notConnectedToInternet))

		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: TestImage.data())
		#expect(await phases.wait(for: .success))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `A view loads its image again when the connection was lost and returned during the load`() async throws {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let monitor = ConnectionMonitorFake()
		let sut = makeScreen(loader: loader, phases: phases, monitor: monitor)
		try #require(await loader.wait(for: .started(url)))

		monitor.setConnected(false)
		monitor.setConnected(true)
		loader.complete(with: ImageLoadingError.connectionFailed(.timedOut))

		try #require(await loader.wait(for: .started(url)))
		try loader.complete(at: 1, with: TestImage.data())
		#expect(await phases.wait(for: .success))
		withExtendedLifetime(sut) {}
	}

	@Test
	func `A view watches the connection once for each load and not for an image in memory`() async throws {
		let loader = ImageDataLoaderSpy()
		let phases = PhaseRecorder()
		let monitor = ConnectionMonitorFake()
		let sut = makeScreen(loader: loader, phases: phases, monitor: monitor)
		try #require(await loader.wait(for: .started(url)))
		try loader.complete(with: TestImage.data())
		try #require(await phases.wait(for: .success))
		#expect(monitor.streamCount == 1)

		sut.screen.isShown = false
		sut.view.layOut()
		sut.screen.isShown = true
		try #require(await phases.wait(for: .success))
		let otherURL = URL(filePath: "/other")
		sut.screen.url = otherURL
		try #require(await loader.wait(for: .started(otherURL)))

		#expect(monitor.streamCount == 2)
		withExtendedLifetime(sut) {}
	}

	private func makeScreen(loader: ImageDataLoaderSpy, phases: PhaseRecorder, monitor: ConnectionMonitorFake) -> HostedScreen {
		HostedScreen(url: url, loader: loader) { screen in
			RemoteImage(url: screen.url) { phase in phases.record(phase) }
				.environment(\.connectionMonitor, monitor)
		}
	}
	#endif

	private func makeSUT(failingWith error: any Error) async throws -> RemoteImageModel {
		let sut = RemoteImageModel()
		let loader = ImageDataLoaderSpy()
		let pipeline = ImagePipeline(loader: loader, cache: nil)
		let request = ImageRequest(url: url, targetSize: nil)
		let load = await startWaiting { await sut.load(request, with: pipeline) }
		try #require(await loader.wait(for: .started(url)))
		loader.complete(with: error)
		try await load.value
		return sut
	}
}
