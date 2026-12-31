# KrakenImage example

An app for iPhone, iPad and Mac that teaches the package of this repo in ten short lessons. Each one shows a result that you can try and the code that makes it, with a button to copy it.

Open `KrakenImageExample.xcodeproj` in Xcode 26 or later, choose the `KrakenImageExample` scheme and a simulator or "My Mac", and run. Xcode also lists the `KrakenImage` and `KrakenImage-Package` schemes, which are for the package and not for the app. On iOS 26 and macOS 26 or later, the controls use Liquid Glass. The app follows the light or dark mode of the system.

**Basics**

- **Show an Image:** a photo from a URL, which fits its space or fills it.
- **Your Own Views:** what to show while the image loads, when it is ready and when it fails.
- **Errors and Retry:** a request that fails, and the button to try again.
- **Animated Images:** a GIF that plays and stops.

**Fast and light**

- **Image Size:** the memory of a photo with all its pixels, and with only the ones that its view needs.
- **Prefetch:** photos that load before you scroll to them.
- **Cache:** how to remove one image, or all of them.

**Go further**

- **Your Own Loader:** URLs with a signature that changes, and one image in memory for all of them.
- **Load Without a View:** the image itself, to share it.
- **Previews and Tests:** a loader that needs no network.

The photos come from [Lorem Picsum](https://picsum.photos), under the [Unsplash license](https://unsplash.com/license), so the app needs a connection.

## Run it on your own device

Create the file `Example/Local.xcconfig` with your team ID and a bundle ID of your own:

```
DEVELOPMENT_TEAM = ABCDE12345
PRODUCT_BUNDLE_IDENTIFIER = com.example.KrakenImageExample
```

Git ignores this file. Do not choose the team in "Signing & Capabilities", because Xcode would write it in the project, which Git tracks.
