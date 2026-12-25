//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
	@Entry var imageDataLoader: any ImageDataLoader = URLSessionImageDataLoader()
}

public extension View {
	/// Sets the loader of every `RemoteImage` inside this view.
	///
	/// A different loader restarts the loads in flight and tries the failed ones again. The images that already show stay,
	/// and an equal loader changes nothing.
	func imageDataLoader(_ loader: any ImageDataLoader) -> some View {
		environment(\.imageDataLoader, loader)
	}
}
