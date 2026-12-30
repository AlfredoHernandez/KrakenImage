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

In the detail of a `NavigationSplitView`, put your content inside a `NavigationStack`. Without it, on an iPhone, SwiftUI can cancel the load when the user opens a second item, and the image never arrives.

## Use less memory

A photo of 4000 × 3000 pixels takes about 48 MB of memory. ``RemoteImage`` keeps only the pixels that it needs to cover its view on the display, so in a small view it takes much less.

Set a target size, in points, in these cases:

- **Your own views:** they can show the image at any size, so without a target size it keeps all its pixels, up to 50 million.
- **An image that zooms:** a `scaleEffect` does not change the size of the view. Use the largest size, or `.zero` for all the pixels.
- **Images that load ahead:** use the same size in both places, as <doc:CachingAndLoaders> says.

```swift
RemoteImage(url: url, targetSize: CGSize(width: 480, height: 720))
	.scaleEffect(zoom)
```

## Use your own views

Switch over the ``RemoteImagePhase``. Make the image resizable, because it can be larger or smaller than the target size.

```swift
RemoteImage(url: url, targetSize: CGSize(width: 120, height: 180), label: Text("Book cover")) { phase in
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

After a failure of the connection, the image also loads again on its own when a lost connection returns, except on watchOS.

For one button that tries again every image on screen that failed, call ``ImageCache/retryFailedImages()``. The images that loaded do not change:

```swift
Button("Reload images") {
	ImageCache.shared.retryFailedImages()
}
```

## Show animated images

Animated images, such as GIFs, play on their own, also with your own views: the image of ``RemoteImagePhase/success(_:)`` changes with each frame. They stay on the first frame when the user turns on Reduce Motion or turns off Animated Images. To show only the first frame, use ``SwiftUICore/View/imageAnimationDisabled(_:)``:

```swift
RemoteImage(url: url)
	.imageAnimationDisabled()
```

``ImageCache/image(from:targetPixelSize:loader:)`` always gives only the first frame.

## Next steps

<doc:CachingAndLoaders> explains what the package keeps, how to load images ahead and how to load the data your way.
