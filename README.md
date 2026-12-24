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

`RemoteImage` shows a spinner while the image loads and a button to try again if it fails. To use your own views, switch over the phase:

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

## Status

Version 1.0 is in progress, and the API can still change. There is no cache yet, so each view downloads its image, and images decode at their full size.
