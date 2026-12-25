# KrakenImage 🐙

KrakenImage 🐙 is a library for showing images from the web in SwiftUI.

```swift
import KrakenImage
import SwiftUI

struct AvatarView: View {
	let url: URL?

	var body: some View {
		RemoteImage(url: url, contentMode: .fill, label: Text("Profile photo"))
			.frame(width: 80, height: 80)
			.clipShape(.circle)
	}
}
```

`RemoteImage` shows a spinner while the image loads and a button to try again if it fails. Give it a frame or an aspect ratio, because its size can change when the image arrives. To use your own views, switch over the phase:

```swift
RemoteImage(url: url, label: Text("Profile photo")) { phase in
	switch phase {
	case .empty: Color.clear
	case .loading: ProgressView()
	case let .success(image): image.resizable().scaledToFit()
	case let .failure(_, retry): Button("Reload", action: retry)
	}
}
```

VoiceOver reads the `label`. Without one, the image is decorative and VoiceOver skips it.

Images decode outside the main thread. To save memory with large images, such as photos in a list, say the size in points at which the image shows:

```swift
RemoteImage(url: url, targetSize: CGSize(width: 80, height: 80), contentMode: .fill)
	.frame(width: 80, height: 80)
```

The image keeps only the pixels that it needs to cover that size on the display, with its aspect ratio. It never gets larger than the original.

## Cache

An image that already loaded shows at once, without the spinner. Views that ask for the same URL at the same time share one download.

- **In memory:** the decoded images, up to a sixteenth of the memory of the device and never more than 256 MB. They do not follow the HTTP expiry, so give an image that changes a new URL.
- **On disk:** the downloaded data, up to 200 MB, for as long as the HTTP cache headers say. Images larger than 10 MB are not stored on disk.

To clear both, for example when the user signs out:

```swift
ImageCache.shared.removeAll()
```

To load images without the cache, in one view or in the whole app from its root view:

```swift
ProfileView().imageCacheDisabled()
```

You can also load the data your way: write an `ImageDataLoader` and set it with `.imageDataLoader(_:)`. It gets the cache in memory and the shared downloads too. Images are shared only between loaders that are equal, and a different loader restarts the loads that have not finished. The cache on disk belongs to the default loader, `URLSessionImageDataLoader()`.

## Example

To see it work, open `Example/KrakenImageExample.xcodeproj` in Xcode and run it on an iPhone or iPad simulator. The [example's README](Example/README.md) says what each screen shows.

## Status

Version 1.0 is in progress, and the API can still change. Without a target size, images decode at their full size.
