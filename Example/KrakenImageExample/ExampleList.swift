//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct ExampleList: View {
	var body: some View {
		NavigationSplitView {
			List {
				Section {
					NavigationLink { TargetSizeScreen() } label: { Label("Target Size", systemImage: "arrow.down.right.and.arrow.up.left") }
					NavigationLink { PhotoGridScreen() } label: { Label("Photo Grid", systemImage: "square.grid.3x3") }
					NavigationLink { PhasesScreen() } label: { Label("Phases", systemImage: "paintbrush") }
					NavigationLink { RetryScreen() } label: { Label("Retry", systemImage: "arrow.clockwise") }
				} footer: {
					Text("Photos from picsum.photos, under the Unsplash license.")
				}
			}
			.navigationTitle("KrakenImage")
		} detail: {
			ContentUnavailableView("Choose an Example", systemImage: "photo.on.rectangle")
		}
	}
}

#Preview {
	ExampleList()
}
