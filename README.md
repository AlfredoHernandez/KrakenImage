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

## Status

Version 1.0 is in progress, and the API can still change. There is no image cache yet, so each view decodes its image again, at its full size unless you set a target size. Downloads use the HTTP cache of `URLSession.shared`, unless you set another loader.
