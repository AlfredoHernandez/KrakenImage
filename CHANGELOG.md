# Changelog

This file lists the changes that matter to apps that use the package. Its format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.2.0] - 2026-12-30

### Added

- `ImageCache.diskLifetime`, to choose how long an image on disk shows without a request, also offline, instead of following the HTTP cache headers. It also keeps images that the server asks not to store. An older image, or one that was saved without a lifetime, first asks the server if it changed, so it needs a connection. It works with the default loader, also inside a loader of your own. Set it each time that the app starts.
- `URLSessionImageDataLoader(downloadLimit:)` and `URLSessionImageDataLoader(session:downloadLimit:)`, to stop the download of a file that is larger than a limit in bytes, with the new error `ImageLoadingError.tooManyBytes`. By default, there is no limit.
- `ImageCache.retryFailedImages()`, to load again, with one call, every `RemoteImage` on screen that shows a failure. It does not repeat a failed prefetch or `image(from:targetPixelSize:loader:)`.

### Changed

- **Breaking:** `ImageLoadingError` has a new case, `tooManyBytes`. A `switch` that lists all the old cases needs the new one or `@unknown default`.
- **Breaking:** code that passes an initializer of `URLSessionImageDataLoader` as a function, such as `URLSessionImageDataLoader.init`, needs a closure, such as `{ URLSessionImageDataLoader() }`. Normal calls do not change.

### Fixed

- An image whose load failed because the connection was lost for a short time now loads again on its own, also when the connection returned before the load failed. As before, this does not work on watchOS.

## [0.1.0] - 2026-12-27

The first release. Until 1.0.0, a minor version can change the API. The package was tried on iPhone and iPad simulators and on a Mac, but not yet on a real iPhone.

The package is now for SwiftUI only. This section compares it with the old UIKit version, which had no release: it was on the `main` branch until commit `d987bb0`.

### Added

- `RemoteImage`, a SwiftUI view that shows an image from a URL, with a spinner, a button to try again, or your own views for each `RemoteImagePhase`.
- Images decode only with the pixels that their view needs, to save memory. `targetSize` sets another size, and your own views need it.
- Limits that protect the memory from huge images: one with more than 50 million pixels gets smaller, and one with more than 200 million, or a GIF with more than 50 million, does not load.
- A new load for the images on screen that failed without a connection, when the connection returns, except on watchOS.
- Animated images, such as GIFs, which play until their view disappears, and `imageAnimationDisabled(_:)`, to show only the first frame.
- `ImageCache`, which keeps images in memory and on disk, and `imageCacheDisabled(_:)`, to load without it.
- `ImageCache.memoryLimit` and `ImageCache.diskLimit`, to change how much the cache keeps.
- `ImageCache.removeImage(for:loader:)`, to remove one image, such as a photo that changed under the same URL.
- `ImageCache.image(from:targetPixelSize:loader:)`, to load an image without a view, such as in a widget.
- One shared download for views that ask for the same image at the same time.
- `prefetchImages(_:targetSize:)`, to load images before they show.
- `ImageDataLoader`, its default `URLSessionImageDataLoader`, and `imageDataLoader(_:)`, to load the data your way.
- `ImageDataLoader.cacheKey(for:)`, so that URLs of the same image, such as signed ones, share it in memory.
- `SampleImageDataLoader`, for previews and tests of your views without the network.
- `ImageLoadingError`, with the reason of a failure and a text for users in its `localizedDescription`.
- A minor version can add cases to `RemoteImagePhase` and `ImageLoadingError`, so a `switch` that lists all of them also needs `@unknown default`.
- A privacy manifest for the App Store: the package collects no data.
- Accessibility labels, and texts in English and Spanish.
- Support for macOS, tvOS, watchOS and visionOS.
- An example app for iPhone, iPad and Mac, with short lessons, and documentation for Xcode.

### Changed

- **Breaking:** the package needs iOS 17 instead of iOS 13, and Swift 6.2 instead of Swift 5.7.
- The image keeps its aspect ratio and, by default, fits inside the view. The UIKit version stretched it. Use `contentMode: .fill` to cover the view and cut what does not fit.
- Data that is not an image is a failure, with a button to try again. The UIKit version showed an empty view.
- Every HTTP status code from 200 to 299 is a success, not only 200.

### Removed

- **Breaking:** all the UIKit API: `KrakenImageBuilder`, `KrakenImageView`, `KrakenImageDataLoader` and `KrakenImageDataLoaderTask`.
- The dependency on `KrakenNetwork`. The package has no dependencies now.

### Move from the UIKit version

| Before | Now |
|---|---|
| `KrakenImageBuilder(url: url).set(to: view).load()` | `RemoteImage(url: url)`. In a UIKit screen, put it in a `UIHostingController`. |
| `KrakenImageBuilder.url(_:)` | Give `RemoteImage` another URL, and it loads that one. |
| `KrakenImageBuilder.cancel()` | Nothing to call: the load stops when the view disappears. |
| `KrakenImageBuilder.withAnimation(_:)` | No option. The built-in content animates, except with Reduce Motion. |
| `KrakenImageBuilder(url:imageLoader:)` | `.imageDataLoader(_:)` on the view, or on one that contains it. |
| `KrakenImageView` | `RemoteImage` |
| `KrakenImageDataLoader.loadImageData(from:completion:)` | `ImageDataLoader.data(from:)`, which is `async throws` and returns the data. The type must also be `Hashable` and `Sendable`. |
| `KrakenImageDataLoaderTask.cancel()` | The task that calls the loader is cancelled, and the loader throws `CancellationError`. |

[Unreleased]: https://github.com/AlfredoHernandez/KrakenImage/compare/0.2.0...main
[0.2.0]: https://github.com/AlfredoHernandez/KrakenImage/compare/0.1.0...0.2.0
[0.1.0]: https://github.com/AlfredoHernandez/KrakenImage/releases/tag/0.1.0
