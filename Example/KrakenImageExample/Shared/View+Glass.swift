//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension View {
	/// Liquid Glass around a control that has none of its own, such as a picker or a toggle.
	@ViewBuilder
	func glassCapsule() -> some View {
		if #available(iOS 26, macOS 26, *) {
			glassEffect(.regular.interactive(), in: .capsule)
		} else {
			background(.regularMaterial, in: .capsule)
		}
	}

	@ViewBuilder
	func glassButton() -> some View {
		if #available(iOS 26, macOS 26, *) {
			buttonStyle(.glass)
		} else {
			buttonStyle(.bordered)
		}
	}

	@ViewBuilder
	func prominentGlassButton() -> some View {
		if #available(iOS 26, macOS 26, *) {
			buttonStyle(.glassProminent)
		} else {
			buttonStyle(.borderedProminent)
		}
	}

	/// Floats the controls over the bottom of a scroll view, which scrolls under them.
	@ViewBuilder
	func floatingControls(@ViewBuilder _ controls: () -> some View) -> some View {
		if #available(iOS 26, macOS 26, *) {
			safeAreaBar(edge: .bottom) {
				GlassEffectContainer(spacing: 12) {
					FloatingControls(controls: controls)
				}
			}
		} else {
			safeAreaInset(edge: .bottom) {
				FloatingControls(controls: controls)
			}
		}
	}
}

private struct FloatingControls<Controls: View>: View {
	@ViewBuilder let controls: Controls

	var body: some View {
		ViewThatFits(in: .horizontal) {
			HStack(spacing: 12) { controls }
			VStack(spacing: 12) { controls }
		}
		.controlSize(.large)
		.padding(.horizontal, 20)
		.padding(.vertical, 12)
	}
}
