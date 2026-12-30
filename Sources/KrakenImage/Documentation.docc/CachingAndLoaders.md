# Caching and loaders

Know what the package keeps, load images ahead and replace the loader.

## What the cache keeps

``ImageCache`` keeps the decoded images in memory. With the default loader, ``URLSessionImageDataLoader``, it also keeps the downloaded data on disk.

| | In memory | On disk |
|---|---|---|
| Limit | A sixteenth of the memory of the device, and never more than 256 MB | 200 MB, and 10 MB for each image |
| Expiry | None | The HTTP cache headers, or your ``ImageCache/diskLifetime`` |
| Loaders | All | The default one, also inside a loader of your own |

With any other loader, also ``URLSessionImageDataLoader/init(session:downloadLimit:)``, the package keeps nothing on disk. After a new launch, each image downloads again, unless the `URLSession` of that loader stored it.

To change the limits, set ``ImageCache/memoryLimit`` and ``ImageCache/diskLimit`` when the app starts, before the first image loads.

Many servers ask to keep an image for only a few minutes, and after that it does not show offline. To decide it yourself, set a lifetime at the same moment:

```swift
ImageCache.shared.diskLifetime = .seconds(30 * 24 * 60 * 60)
```

An image younger than that shows without a request. An older one asks the server if it changed, so it needs a connection.

An image in memory does not expire, so give an image that changes a new URL, or remove the old one. If your loader has a cache key, the new URL needs a new key.

Views that ask for the same image at the same time share one download.

## Clear the cache

``ImageCache/removeAll()`` clears the memory and the disk, but the images on screen stay. To load those again too, give their view a new identity:

```swift
struct CoverScreen: View {
	let url: URL?
	@State private var coverID = 0

	var body: some View {
		VStack {
			RemoteImage(url: url)
				.id(coverID)
			Button("Clear images") {
				ImageCache.shared.removeAll()
				coverID += 1
			}
		}
	}
}
```

``ImageCache/removeImage(for:loader:)`` removes only one, such as a profile photo that changed under the same URL. If its view uses your own loader, give that loader too. A view that shows the image also needs a new identity.

To load without the cache, use ``SwiftUICore/View/imageCacheDisabled(_:)``.

## Load images ahead

``SwiftUICore/View/prefetchImages(_:targetSize:)`` loads images into the cache before their views appear. Give it only the ones that come next, and the same target size as their ``RemoteImage``. With another one, the image can load again when it appears.

```swift
CoverPage(book: book)
	.prefetchImages(nextCoverURLs, targetSize: CGSize(width: 120, height: 180))
```

## Load an image without a view

The views of a widget do not wait for an image. Load it with ``ImageCache/image(from:targetPixelSize:loader:)`` while you make the timeline, and keep it in the entry. If the load fails, ask for a new timeline soon:

```swift
func timeline(for configuration: BookIntent, in context: Context) async -> Timeline<BookEntry> {
	let size = CGSize(width: 480, height: 480)
	let cover = try? await ImageCache.shared.image(from: configuration.coverURL, targetPixelSize: size)
	let policy: TimelineReloadPolicy = cover == nil ? .after(.now.addingTimeInterval(15 * 60)) : .never
	return Timeline(entries: [BookEntry(date: .now, cover: cover)], policy: policy)
}
```

The image covers the size, so make it resizable in the view of the entry:

```swift
if let cover = entry.cover {
	Image(decorative: cover, scale: 1)
		.resizable()
		.scaledToFill()
}
```

Widgets have little memory, so always give a size, and the same one for each size of the widget: an image that is already in memory can be larger than the size that you ask for. A widget is another process, so it does not share the cache of the app. If your views use your own loader, give it here too.

## Limit the size of each download

By default, the loader downloads each file whole, whatever its size. For images that you do not control, such as the ones of your users, set a limit in bytes on the view that contains them:

```swift
FeedScreen()
	.imageDataLoader(URLSessionImageDataLoader(downloadLimit: 5_000_000))
```

A larger file stops and fails with ``ImageLoadingError/tooManyBytes``. Give the same loader to ``ImageCache/image(from:targetPixelSize:loader:)`` and ``ImageCache/removeImage(for:loader:)``.

## Replace the loader

Write a type that conforms to ``ImageDataLoader`` and set it with ``SwiftUICore/View/imageDataLoader(_:)``. It can also wrap the default loader. This one asks the server for a smaller file:

```swift
struct SmallImageDataLoader: ImageDataLoader {
	let width: Int
	private let loader = URLSessionImageDataLoader()

	init(width: Int) {
		self.width = width
	}

	func data(from url: URL) async throws -> Data {
		let query = [URLQueryItem(name: "width", value: "\(width)")]
		return try await loader.data(from: url.appending(queryItems: query))
	}
}
```

The cache compares loaders:

- Equal loaders share their images and downloads. Two values of this type are equal when they have the same width.
- Different loaders never share them. A different loader also restarts the loads that have not finished, and tries the failed ones again. The images that already show stay, until their view gets a new identity.
- A class or an actor is equal only to itself. Keep one instance, such as in a `@State` property: a new one in each `body` finds nothing in the cache.

If the URL of an image changes but the image does not, such as with a signature that expires, write ``ImageDataLoader/cacheKey(for:)`` too. URLs with the same key share one image in memory:

```swift
func cacheKey(for url: URL) -> URL {
	guard var components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
	components.percentEncodedQueryItems?.removeAll { ["signature", "expires"].contains($0.name) }
	return components.url ?? url
}
```

The method must return `URL`. With `URL?` or another name, the code compiles, but the key is still the whole URL. A loader that wraps another one must call its `cacheKey(for:)`, if it has one.

If your loader has its own `URLSession`, that session decides what it stores on disk, and ``ImageCache`` does not clear it. The memory limit counts, but ``ImageCache/diskLimit`` and ``ImageCache/diskLifetime`` do not.
