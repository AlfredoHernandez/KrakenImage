# KrakenImage example

An app for iPhone and iPad that uses the package of this repo. Open `KrakenImageExample.xcodeproj` in Xcode 26 or later, choose a simulator and run. To run it on your own device, choose your team in "Signing & Capabilities" first.

- **Target Size:** the same photo with and without `targetSize`.
- **Photo Grid:** many photos that show at once when you come back, and a button that clears the cache.
- **Phases:** your own views for each phase of `RemoteImage`.
- **Retry:** a request that fails, and the button to try again.

The photos come from [Lorem Picsum](https://picsum.photos), under the [Unsplash license](https://unsplash.com/license), so the app needs a connection.
