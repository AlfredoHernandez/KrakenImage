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
	struct AccessibilityElement: Equatable {
		let role: NSAccessibility.Role?
		let label: String?
		var inputLabels = [String]()
	}

	private let window: NSWindow

	init(size: CGSize = CGSize(width: 200, height: 200), @ViewBuilder content: () -> some View) {
		window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
		window.isReleasedWhenClosed = false
		window.contentView = NSHostingView(rootView: content())
		window.layoutIfNeeded()
	}

	/// Applies the changes of the state now instead of at the end of the run loop.
	func layOut() {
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

	var accessibilityElements: [AccessibilityElement] {
		Self.turnOnAccessibility()
		window.layoutIfNeeded()
		return window.contentView.map { Self.descendants(of: $0) } ?? []
	}

	/// For content that gives no event to wait for. Returns false when the test's time limit cancels it.
	func waitForAccessibilityElement(labeled label: String) async -> Bool {
		while !accessibilityElements.contains(where: { $0.label == label }) {
			if Task.isCancelled {
				return false
			}
			await Task.yield()
		}
		return true
	}

	/// SwiftUI builds its accessibility tree only after an assistive app sets this attribute. The method has no
	/// replacement but it is deprecated, so the selector avoids a warning.
	private static func turnOnAccessibility() {
		let setter = NSSelectorFromString("accessibilitySetValue:forAttribute:")
		NSApplication.shared.perform(setter, with: true, with: "AXEnhancedUserInterface")
	}

	/// SwiftUI's elements do not declare `NSAccessibilityProtocol`, so a cast to it drops them.
	private static func descendants(of element: AnyObject) -> [AccessibilityElement] {
		let children = (element.accessibilityChildren?() ?? []).map { $0 as AnyObject }
		return children.flatMap { child in
			let element = AccessibilityElement(
				role: child.accessibilityRole?(),
				label: child.accessibilityLabel?(),
				inputLabels: child.accessibilityUserInputLabels?() ?? [],
			)
			return [element] + descendants(of: child)
		}
	}
}
#endif
