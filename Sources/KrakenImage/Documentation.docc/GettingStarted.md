# Getting started

Show your first image, choose its size and use your own views.

## Show an image

Import the package and give ``RemoteImage`` a URL. Give it a frame or an aspect ratio too, because its size can change when the image arrives.

```swift
import KrakenImage
import SwiftUI

struct CoverView: View {
	let url: URL?

	var body: some View {
		RemoteImage(url: url, label: Text("Book cover"))
			.frame(width: 120, height: 180)
	}
}
```

VoiceOver reads the label. Without one, the image is decorative and VoiceOver skips it.

The load starts when the view appears and stops when it disappears. A new URL starts a new load. With no URL, nothing loads.

## Use less memory

Without a target size, an image keeps all its pixels, up to 50 million. A photo of 4000 × 3000 pixels takes about 48 MB of memory, also in a small view. Give the size in points at which the image shows:

```swift
RemoteImage(url: url, targetSize: CGSize(width: 120, height: 180), contentMode: .fill)
	.frame(width: 120, height: 180)
```

The image then keeps only the pixels that it needs to cover that size on the display.

## Use your own views

Switch over the ``RemoteImagePhase``. Make the image resizable, because it can be larger or smaller than the target size.

```swift
RemoteImage(url: url, label: Text("Book cover")) { phase in
	switch phase {
	case .empty:
		Text("No cover")
	case .loading:
		ProgressView()
	case let .success(image):
		image.resizable().scaledToFit()
	case let .failure(error, retry):
		VStack {
			Text(error.localizedDescription)
			Button("Reload", action: retry)
		}
	@unknown default:
		EmptyView()
	}
}
```

A minor version can add phases, and `@unknown default` is for those. ``ImageLoadingError`` has texts for users in English and Spanish. If your own loader throws its own errors, make them conform to `LocalizedError`.

## Next steps

<doc:CachingAndLoaders> explains what the package keeps, how to load images ahead and how to load the data your way.
