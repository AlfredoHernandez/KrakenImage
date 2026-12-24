//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if canImport(AppKit)
import AppKit
import SwiftUI
import Testing

/// SwiftUI starts and cancels tasks only for views in a window. This one never shows on the screen.
@MainActor
final class HostedView {
	private let window: NSWindow

	init(size: CGSize = CGSize(width: 200, height: 200), @ViewBuilder content: () -> some View) {
		window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
		window.isReleasedWhenClosed = false
		window.contentView = NSHostingView(rootView: content())
		window.layoutIfNeeded()
	}

	/// Buttons get clicks only in an ordered window, so this orders a transparent one outside the screen.
	func click(at point: CGPoint) throws {
		window.alphaValue = 0
		window.setFrameOrigin(CGPoint(x: -10000, y: -10000))
		window.orderFrontRegardless()
		defer { window.orderOut(nil) }
		for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
			let event = try #require(NSEvent.mouseEvent(
				with: type,
				location: point,
				modifierFlags: [],
				timestamp: 0,
				windowNumber: window.windowNumber,
				context: nil,
				eventNumber: 0,
				clickCount: 1,
				pressure: 1,
			))
			window.sendEvent(event)
		}
	}
}
#endif
