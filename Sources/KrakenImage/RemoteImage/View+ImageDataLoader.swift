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
	/// Only loads that start later use a new loader. It does not restart a load in flight or retry a failed one.
	func imageDataLoader(_ loader: any ImageDataLoader) -> some View {
		environment(\.imageDataLoader, loader)
	}
}
