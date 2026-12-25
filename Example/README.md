# KrakenImage example

An app for iPhone and iPad that uses the package of this repo. Open `KrakenImageExample.xcodeproj` in Xcode 26 or later, choose the `KrakenImageExample` scheme and a simulator, and run. Xcode also lists the `KrakenImage` scheme, which only builds the package.

- **Target Size:** the same photo with all its pixels, and with only the ones that its view needs.
- **Photo Grid:** many photos, which load before you scroll to them and show at once when you come back, and a button that clears the cache.
- **Phases:** your own views for each phase of `RemoteImage`.
- **Retry:** a request that fails, and the button to try again.

The photos come from [Lorem Picsum](https://picsum.photos), under the [Unsplash license](https://unsplash.com/license), so the app needs a connection.

## Run it on your own device

Create the file `Example/Local.xcconfig` with your team ID and a bundle ID of your own:

```
DEVELOPMENT_TEAM = ABCDE12345
PRODUCT_BUNDLE_IDENTIFIER = com.example.KrakenImageExample
```

Git ignores this file. Do not choose the team in "Signing & Capabilities", because Xcode would write it in the project, which Git tracks.
