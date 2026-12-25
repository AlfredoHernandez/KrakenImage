# ``KrakenImage``

Load images from the web and show them in SwiftUI.

## Overview

``RemoteImage`` loads an image from a URL and shows it. While the image loads it shows a spinner, and if the load fails, a button to try again. You can use your own views instead.

Images decode outside the main thread. ``ImageCache`` keeps them, and the ones in memory show at once the next time.

## Topics

### Essentials

- <doc:GettingStarted>
- ``RemoteImage``
- ``SwiftUICore/View/imageAnimationDisabled(_:)``

### Phases of a load

- ``RemoteImagePhase``
- ``ImageLoadingError``
- ``DefaultRemoteImageContent``

### Cache and prefetch

- <doc:CachingAndLoaders>
- ``ImageCache``
- ``SwiftUICore/View/imageCacheDisabled(_:)``
- ``SwiftUICore/View/prefetchImages(_:targetSize:)``

### Loaders

- ``ImageDataLoader``
- ``URLSessionImageDataLoader``
- ``SampleImageDataLoader``
- ``SwiftUICore/View/imageDataLoader(_:)``
