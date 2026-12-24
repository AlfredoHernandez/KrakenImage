//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
	@Entry var imageDataLoader: any ImageDataLoader = URLSessionImageDataLoader()
}

public extension View {
	/// Sets the loader of every `RemoteImage` inside this view. Images that are already loaded do not load again.
	func imageDataLoader(_ loader: any ImageDataLoader) -> some View {
		environment(\.imageDataLoader, loader)
	}
}
