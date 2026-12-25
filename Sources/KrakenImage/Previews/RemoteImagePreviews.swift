//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

#if DEBUG
import SwiftUI

#Preview("Empty") {
	LightAndDarkPreview {
		RemoteImage(url: nil)
	}
}

#Preview("Loading") {
	LightAndDarkPreview {
		RemoteImage(url: previewURL)
	}
	.imageDataLoader(SampleImageDataLoader.loading)
}

#Preview("Success") {
	LightAndDarkPreview {
		RemoteImage(url: previewURL, label: Text(verbatim: "Sun over two hills"))
	}
	.imageDataLoader(SampleImageDataLoader.image)
}

#Preview("Success, fill") {
	LightAndDarkPreview {
		RemoteImage(url: previewURL, contentMode: .fill, label: Text(verbatim: "Sun over two hills"))
	}
	.imageDataLoader(SampleImageDataLoader.image)
}

#Preview("Failure") {
	LightAndDarkPreview {
		RemoteImage(url: previewURL)
	}
	.imageDataLoader(SampleImageDataLoader.failure)
}

#Preview("Failure, large text") {
	LightAndDarkPreview {
		RemoteImage(url: previewURL)
	}
	.imageDataLoader(SampleImageDataLoader.failure)
	.dynamicTypeSize(.accessibility5)
}

#Preview("Failure in a list") {
	List {
		ForEach([80.0, 120, 250], id: \.self) { side in
			RemoteImage(url: previewURL).frame(width: side, height: side)
		}
	}
	.imageDataLoader(SampleImageDataLoader.failure)
}

#Preview("Long and small sizes") {
	LightAndDarkPreview {
		SizesPreview()
	}
}

#Preview("Custom content") {
	LightAndDarkPreview {
		CustomContentPreview()
	}
}

let previewURL = URL(string: "https://example.com/landscape.png")

struct LightAndDarkPreview<Content: View>: View {
	@ViewBuilder let content: Content

	var body: some View {
		VStack(spacing: 0) {
			ForEach([ColorScheme.light, .dark], id: \.self) { colorScheme in
				content
					.padding()
					.frame(maxWidth: .infinity, maxHeight: .infinity)
					.background(colorScheme == .light ? .white : .black)
					.environment(\.colorScheme, colorScheme)
			}
		}
	}
}

struct SizesPreview: View {
	private let loaders = [SampleImageDataLoader.loading, .image, .failure]

	var body: some View {
		VStack {
			ForEach(loaders, id: \.self) { loader in
				HStack {
					RemoteImage(url: previewURL, contentMode: .fill).frame(height: 56)
					ForEach([64.0, 32, 16], id: \.self) { side in
						RemoteImage(url: previewURL, contentMode: .fill).frame(width: side, height: side)
					}
				}
				.imageDataLoader(loader)
			}
		}
	}
}

struct CustomContentPreview: View {
	private let loaders = [SampleImageDataLoader.loading, .image, .failure]

	var body: some View {
		HStack {
			ForEach(loaders, id: \.self) { loader in
				RemoteImage(url: previewURL) { phase in
					switch phase {
					case .empty: Color.clear
					case .loading: Text(verbatim: "Loading…")
					case let .success(image): image.resizable().scaledToFill().frame(width: 90, height: 90).clipShape(.circle)
					case let .failure(_, retry): Button(action: retry) { Text(verbatim: "Reload") }
					}
				}
				.imageDataLoader(loader)
				.frame(maxWidth: .infinity)
			}
		}
	}
}
#endif
