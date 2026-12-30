<p align="center">
	<img src="docs/images/logo.svg" width="140" alt="KrakenImage logo: a turquoise kraken on dark teal">
</p>

<h1 align="center">KrakenImage</h1>

<p align="center">
	Load, cache and show images from the web in SwiftUI.<br>
	One view, every Apple platform, no dependencies.
</p>

<p align="center">
	<a href="https://github.com/AlfredoHernandez/KrakenImage/actions/workflows/ci.yml"><img src="https://github.com/AlfredoHernandez/KrakenImage/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status"></a>
	<a href="https://github.com/AlfredoHernandez/KrakenImage/releases"><img src="https://img.shields.io/github/v/release/AlfredoHernandez/KrakenImage" alt="Latest release"></a>
	<a href="#requirements"><img src="https://img.shields.io/badge/Swift-6.2-F05138" alt="Swift 6.2"></a>
	<a href="#requirements"><img src="https://img.shields.io/badge/platforms-iOS%20%7C%20macOS%20%7C%20tvOS%20%7C%20watchOS%20%7C%20visionOS-2FA8F0" alt="Platforms: iOS, macOS, tvOS, watchOS and visionOS"></a>
	<a href="LICENSE"><img src="https://img.shields.io/github/license/AlfredoHernandez/KrakenImage" alt="MIT license"></a>
</p>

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

<p align="center">
	<img src="docs/images/prefetch.jpg" width="240" alt="The Prefetch lesson of the example app: a row of photos and the code that loads the next ones">
	<img src="docs/images/animated-images.jpg" width="240" alt="The Animated Images lesson of the example app: a GIF of a sun over green hills and the line of code that shows it">
</p>

**Contents:** [Features](#features) · [Requirements](#requirements) · [Installation](#installation) · [Basic uses](#basic-uses) · [Image size](#image-size) · [Animated images](#animated-images) · [Accessibility](#accessibility) · [Cache](#cache) · [Prefetch](#prefetch) · [Without a view](#load-an-image-without-a-view) · [Your own loader](#use-your-own-loader) · [Previews and tests](#previews-and-tests) · [Example app](#example-app)

## Features

- Shows a spinner while the image loads and a button to try again if it fails, or your own views.
- Loads the images on screen again on its own when the device was offline and the connection returns, except on watchOS.
- Decodes images outside the main thread, and only with the pixels that their view needs, to save memory.
- Keeps images in memory and on disk. Views that ask for the same image share one download.
- Loads the next images of a list before the user scrolls to them.
- Lets you replace the code that loads the data.
- Plays animated images, such as GIFs, one frame at a time, so it does not keep all of them in memory.
- Works with VoiceOver, Voice Control and Reduce Motion. Its texts are in English and Spanish.
- Has no dependencies.

A widget cannot use `RemoteImage`, because its views do not wait for an image: [load the image without a view](#load-an-image-without-a-view) there.

## Requirements

- iOS 17, macOS 14, tvOS 17, watchOS 10 or visionOS 1, or later
- Swift 6.2, which comes with Xcode 26, or later

## Installation

KrakenImage is new. Until version 1.0.0, a minor version, such as 0.3.0, can change the API, so the steps below only accept the fixes of 0.2. It was tried on iPhone and iPad simulators and on a Mac, but not yet on a real iPhone. The tvOS, watchOS and visionOS versions build, but nobody has tried them on screen.

**In Xcode:** choose File > Add Package Dependencies, enter `https://github.com/AlfredoHernandez/KrakenImage.git`, and set the dependency rule to "Up to Next Minor Version" from `0.2.0`.

**In `Package.swift`:** add the package, and the product to your target. The `platforms` of your package must be at least the ones above:

```swift
dependencies: [
	.package(url: "https://github.com/AlfredoHernandez/KrakenImage.git", .upToNextMinor(from: "0.2.0")),
],
targets: [
	.target(name: "MyApp", dependencies: ["KrakenImage"]),
],
```

## Basic uses

**Show the whole image.** Give `RemoteImage` a frame or an aspect ratio, because its size can change when the image arrives:

```swift
RemoteImage(url: url)
	.frame(height: 200)
```

**Fill a shape**, and cut what does not fit:

```swift
RemoteImage(url: url, contentMode: .fill)
	.frame(width: 120, height: 120)
	.clipShape(.rect(cornerRadius: 16))
```

**Say what the image shows** to people who use VoiceOver:

```swift
RemoteImage(url: url, label: Text("The beach at sunset"))
```

**Show images in a list:**

```swift
List(photos) { photo in
	HStack {
		RemoteImage(url: photo.url, contentMode: .fill)
			.frame(width: 60, height: 60)
			.clipShape(.rect(cornerRadius: 8))
		Text(photo.title)
	}
}
```

**Use your own views** for each phase of the load:

```swift
RemoteImage(url: url, targetSize: CGSize(width: 80, height: 80), label: Text("Profile photo")) { phase in
	switch phase {
	case .empty: Color.clear
	case .loading: ProgressView()
	case let .success(image): image.resizable().scaledToFit()
	case let .failure(_, retry): Button("Reload", action: retry)
	@unknown default: Color.clear
	}
}
```

Your own views can show the image at any size, so without a target size it keeps all its pixels.

A minor version can add phases, and `@unknown default` is for those. To tell the user why an image did not load, show the `localizedDescription` of the error. If your own loader throws its own errors, make them conform to `LocalizedError`.

**Try again the images that failed**, all the ones on screen with one button:

```swift
Button("Reload images") {
	ImageCache.shared.retryFailedImages()
}
```

The images that loaded do not change.

**Clear the images**, such as when the user signs out:

```swift
ImageCache.shared.removeAll()
```

The images on screen stay. [Cache](#cache) says how to load them again.

## Image size

To save memory, the image keeps only the pixels that it needs to cover its view on the display. If the view gets much larger, the image loads again, and the old one shows until then.

To use another size, such as for an image that zooms, set `targetSize` in points, or `.zero` to keep all the pixels:

```swift
RemoteImage(url: url, targetSize: CGSize(width: 800, height: 600))
	.scaleEffect(zoom)
```

To protect the memory from huge images, one with more than 50 million pixels gets smaller, and one with more than 200 million, or a GIF with more than 50 million, does not load. These limits can change in any version.

## Animated images

GIF, APNG, animated WebP and animated HEIC images play on their own until their view disappears. Lazy stacks and lists stop the ones that are far from the screen. If the view gets much larger, the animation starts again. With your own views, `.success` gives each new frame, so you write nothing more. To show only the first frame:

```swift
RemoteImage(url: url)
	.imageAnimationDisabled()
```

The first frame also shows alone when the user turns on Reduce Motion or turns off Animated Images, and for images with more than 10 million pixels in each frame. Animated AVIF images and `ImageCache.image(from:)` also give only the first frame.

## Accessibility

VoiceOver reads the `label`. Without one, the image is decorative and VoiceOver skips it. The built-in button to try again also says the label, so the user knows which image did not load.

## Cache

An image that is in memory shows at once, without the spinner.

- **In memory:** the decoded images, and the files of the animated ones, up to a sixteenth of the memory of the device and never more than 256 MB. They do not follow the HTTP expiry, so give an image that changes a new URL.
- **On disk:** the downloaded data, up to 200 MB, for as long as the HTTP cache headers say, or the time that you set. Images larger than 10 MB are not stored on disk.

These limits are only the default ones, and a minor version can change them. To set your own, in bytes, do it when the app starts, before the first image loads:

```swift
ImageCache.shared.memoryLimit = 100_000_000
ImageCache.shared.diskLimit = 500_000_000
```

An image larger than 5% of the disk limit is not stored on disk. Zero turns off that part of the cache. Any other disk limit is 5 MiB or more.

Many servers ask to keep an image for only a few minutes. To show it for longer without a request, also offline, set a time of your own:

```swift
ImageCache.shared.diskLifetime = .seconds(30 * 24 * 60 * 60)
```

To clear both, for example when the user signs out, call `ImageCache.shared.removeAll()`. It does not refresh the images on screen. For a button that clears the cache and loads them again, also give their view a new `id`:

```swift
struct PhotoScreen: View {
	let url: URL?
	@State private var imageID = 0

	var body: some View {
		VStack {
			RemoteImage(url: url)
				.id(imageID)
			Button("Clear images") {
				ImageCache.shared.removeAll()
				imageID += 1
			}
		}
	}
}
```

To remove only one, such as a profile photo that changed under the same URL, call `ImageCache.shared.removeImage(for: url)`. If its view uses your own loader, give that loader too. A view that shows the image keeps it, so also give that view a new `id`.

To load images without the cache, in one view or in the whole app from its root view:

```swift
ProfileView().imageCacheDisabled()
```

## Prefetch

To have the images ready before the user scrolls to them, give the grid or the list the URLs that come next, with the same target size as its images:

```swift
struct PhotoGrid: View {
	let photos: [Photo]
	@State private var shownIDs = Set<Photo.ID>()
	private let imageSize = CGSize(width: 120, height: 120)

	var body: some View {
		LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))]) {
			ForEach(photos) { photo in
				RemoteImage(url: photo.url, targetSize: imageSize, contentMode: .fill)
					.frame(width: imageSize.width, height: imageSize.height)
					.onAppear { shownIDs.insert(photo.id) }
					.onDisappear { shownIDs.remove(photo.id) }
			}
		}
		.prefetchImages(nextURLs, targetSize: imageSize)
	}

	private var nextURLs: [URL] {
		guard let last = photos.lastIndex(where: { shownIDs.contains($0.id) }) else { return [] }
		return photos[(last + 1)...].prefix(12).map(\.url)
	}
}
```

It loads the first URLs first, only a few at a time, so that the images on screen do not wait. When the URLs change, it stops the loads of the ones that are no longer there, and when the view disappears, all of them. An image that already shows its spinner keeps its load. Without the cache it does nothing.

## Load an image without a view

`ImageCache.shared` also gives you the image itself, such as for a widget or to share it:

```swift
let cover = try await ImageCache.shared.image(from: url, targetPixelSize: CGSize(width: 480, height: 480))
```

The size is in pixels, and the image covers it, so it can be larger. If your views use your own loader, give it here too.

In a widget, load the image while you make the timeline, keep it in the entry and show it with `Image(decorative: cover, scale: 1).resizable()`. Widgets have little memory, so always give a size there, and the same one for each size of the widget.

## Use your own loader

To load the data your way, write an `ImageDataLoader`. This one adds an authorization header, only for your own server, so that no other server gets the token:

```swift
struct AuthorizedImageDataLoader: ImageDataLoader {
	private static let session = {
		let configuration = URLSessionConfiguration.default
		configuration.urlCache = nil
		return URLSession(configuration: configuration)
	}()

	let host: String
	let token: String

	func data(from url: URL) async throws -> Data {
		var request = URLRequest(url: url)
		if url.scheme == "https", url.host() == host {
			request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
		}
		do {
			let (data, response) = try await Self.session.data(for: request)
			guard let response = response as? HTTPURLResponse, 200 ... 299 ~= response.statusCode else {
				throw URLError(.badServerResponse)
			}
			return data
		} catch {
			// URLSession reports a cancelled task as a URLError, but a loader must throw CancellationError.
			try Task.checkCancellation()
			throw error
		}
	}
}
```

Set it for all the images inside a view:

```swift
ProfileView()
	.imageDataLoader(AuthorizedImageDataLoader(host: "images.example.com", token: token))
```

- **Equality:** images and downloads are shared only between loaders that are equal. Two of these are equal when they have the same host and token, so a new token does not get the images of the old one from the cache. A class or an actor is equal only to itself: keep one instance, and do not create it in `body`.
- **Images on screen:** a new loader does not change the images that already show. When the user changes, also give the view a new `id`, such as the ID of the user.
- **Redirects:** `URLSession` does not send the authorization header again after a redirect.
- **Cache:** your loader gets the cache in memory and the shared downloads. The cache on disk belongs to the default loader, `URLSessionImageDataLoader()`. This example turns off the HTTP cache of its session, because `ImageCache` does not clear it.

### Signed URLs

Some servers sign their URLs, so the URL of one image changes all the time. Give those URLs one cache key, and an image in memory shows at once with each new signature:

```swift
struct SignedImageDataLoader: ImageDataLoader {
	private let loader = URLSessionImageDataLoader()

	func data(from url: URL) async throws -> Data {
		try await loader.data(from: url)
	}

	func cacheKey(for url: URL) -> URL {
		guard var components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
		components.percentEncodedQueryItems?.removeAll { ["signature", "expires"].contains($0.name) }
		return components.url ?? url
	}
}
```

Remove only the names that your server uses for the signature, and keep each part that changes the image, such as its size. When the image itself changes, its key must change too. The cache on disk still uses the whole URL.

## Previews and tests

`SampleImageDataLoader` never uses the network. It gives your views an image, a failure or a load that does not end:

```swift
#Preview("Failure") {
	CoverView(url: URL(string: "https://example.com/cover.jpg"))
		.imageDataLoader(SampleImageDataLoader.failure)
}
```

The others are `.image` and `.loading`. The cache keeps the sample image too, so a test that needs the loading phase needs its own URL, or `.imageCacheDisabled()`.

## Example app

Open `Example/KrakenImageExample.xcodeproj` in Xcode and run it on an iPhone or iPad simulator, or on your Mac. The [example's README](Example/README.md) says what each screen shows. Its photos, also in the screenshots above, come from [Lorem Picsum](https://picsum.photos), which takes them from [Unsplash](https://unsplash.com/license).

## More

- Documentation: choose Product > Build Documentation in Xcode. Its articles are also in the repo: [Getting started](Sources/KrakenImage/Documentation.docc/GettingStarted.md) and [Caching and loaders](Sources/KrakenImage/Documentation.docc/CachingAndLoaders.md).
- [Changelog](CHANGELOG.md), with how to move from the old UIKit version.
- [How to contribute](CONTRIBUTING.md) and report a bug. For a security problem, read [Security](SECURITY.md) first.
- [MIT license](LICENSE).
