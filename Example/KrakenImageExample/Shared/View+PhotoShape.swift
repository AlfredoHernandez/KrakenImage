//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension View {
	func photoShape(maxWidth: CGFloat = 480) -> some View {
		aspectRatio(3 / 2, contentMode: .fit)
			.clipShape(.rect(cornerRadius: 16))
			.frame(maxWidth: maxWidth)
	}
}
