//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension Color {
	static let abyss = Color(hex: 0x0B1020)
	static let card = Color(hex: 0x141B33)
	static let turquoise = Color(hex: 0x4DE1C1)
	static let foam = Color(hex: 0xEAF0FF)
	static let mist = Color(hex: 0xA9B4D0)

	static let surface = Color(hex: 0x15505C)
	static let twilight = Color(hex: 0x10294A)
	static let trench = Color(hex: 0x03050C)

	private init(hex: UInt32) {
		self.init(
			red: Double(hex >> 16 & 0xFF) / 255,
			green: Double(hex >> 8 & 0xFF) / 255,
			blue: Double(hex & 0xFF) / 255,
		)
	}
}

extension View {
	/// The palette has only dark backgrounds, so the app is always dark.
	func oceanTheme() -> some View {
		foregroundStyle(Color.foam)
			.tint(.turquoise)
			.background {
				LinearGradient(colors: [.surface, .twilight, .abyss, .trench], startPoint: .top, endPoint: .bottom)
					.ignoresSafeArea()
			}
			.preferredColorScheme(.dark)
	}
}
