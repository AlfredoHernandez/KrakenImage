//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension View {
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
				.background(.regularMaterial, in: .buttonBorder)
		}
	}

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
		// Larger controls would cover most of a small screen.
		.dynamicTypeSize(...DynamicTypeSize.accessibility1)
		.padding(.horizontal, 20)
		.padding(.vertical, 12)
	}
}
