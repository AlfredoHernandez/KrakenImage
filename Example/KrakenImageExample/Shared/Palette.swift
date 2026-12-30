//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension Color {
	static let primaryText = Color(light: 0x0B1020, dark: 0xEAF0FF)
	static let secondaryText = Color(light: 0x4A5878, dark: 0xA9B4D0)
	static let brand = Color(light: 0x0A6E62, dark: 0x4DE1C1)
	static let card = Color(light: 0xFFFFFF, dark: 0x141B33)

	fileprivate static let oceanDepths = [
		Color(light: 0xC9F0E8, dark: 0x15505C),
		Color(light: 0xDDEBFA, dark: 0x10294A),
		Color(light: 0xEAF0FF, dark: 0x0B1020),
		Color(light: 0xF8FAFF, dark: 0x03050C),
	]

	private init(light: UInt32, dark: UInt32) {
		#if os(macOS)
		self.init(nsColor: NSColor(name: nil) { appearance in
			let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
			return NSColor(Color(hex: isDark ? dark : light))
		})
		#else
		self.init(uiColor: UIColor { traits in
			UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
		})
		#endif
	}

	private init(hex: UInt32) {
		self.init(
			red: Double(hex >> 16 & 0xFF) / 255,
			green: Double(hex >> 8 & 0xFF) / 255,
			blue: Double(hex & 0xFF) / 255,
		)
	}
}

extension View {
	func oceanTheme() -> some View {
		foregroundStyle(Color.primaryText)
			.tint(.brand)
			.background {
				LinearGradient(colors: Color.oceanDepths, startPoint: .top, endPoint: .bottom)
					.ignoresSafeArea()
			}
	}
}
