//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct DemoNote: View {
	private let text: String

	init(_ text: String) {
		self.text = text
	}

	var body: some View {
		Text(text)
			.font(.callout)
			.foregroundStyle(Color.secondaryText)
			.multilineTextAlignment(.center)
	}
}
