//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
@testable import KrakenImage
import SwiftUI

/// A hosted view whose content changes when the test changes the screen.
@MainActor
final class HostedScreen {
	@MainActor
	@Observable
	final class Screen {
		var url: URL?
		var targetSize: CGSize?
		var displayScale: CGFloat
		var loader: any ImageDataLoader
		var isShown = true
		let cache = ImageCache(memoryLimit: .max)

		init(url: URL?, targetSize: CGSize?, displayScale: CGFloat, loader: any ImageDataLoader) {
			self.url = url
			self.targetSize = targetSize
			self.displayScale = displayScale
			self.loader = loader
		}
	}

	let screen: Screen
	let view: HostedView

	init(
		url: URL?,
		targetSize: CGSize? = nil,
		displayScale: CGFloat = 1,
		loader: any ImageDataLoader,
		@ViewBuilder content: @escaping (Screen) -> some View,
	) {
		let screen = Screen(url: url, targetSize: targetSize, displayScale: displayScale, loader: loader)
		self.screen = screen
		view = HostedView { ScreenView(screen: screen, content: content) }
	}
}

private struct ScreenView<Content: View>: View {
	let screen: HostedScreen.Screen
	@ViewBuilder let content: (HostedScreen.Screen) -> Content

	var body: some View {
		if screen.isShown {
			content(screen)
				.imageDataLoader(screen.loader)
				.environment(\.imageCache, screen.cache)
				.environment(\.displayScale, screen.displayScale)
		}
	}
}
#endif
