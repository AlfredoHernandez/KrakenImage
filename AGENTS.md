# KrakenImage

Open source Swift package that loads and shows web images in SwiftUI, with the `RemoteImage` view. It has no image cache yet, so each view decodes its image again, at its full size or, if the view has a `targetSize`, at the smallest size that covers it. The default loader uses `URLSession.shared`, with its HTTP cache. It never imports UIKit or AppKit. Swift 6 language mode, no dependencies. iOS 17, macOS 14, tvOS 17, watchOS 10 and visionOS 1, and later.

## Git

- Branch names use the `feature/`, `fix/`, `chore/` or `docs/` prefix.
- PR titles start with the ticket, such as `[KIMG-1]`. Commit subjects have no ticket prefix.
- The package has no version tags yet. Tagging is a release: ask first.

## Map

- `Sources/KrakenImage/Loading/`: the `ImageDataLoader` protocol, its `URLSession` implementation, `ImageDecoder`, which turns data into an image with ImageIO, and the errors that they throw. `ImageRequest` is the URL and the target size in pixels, so two views with the same request show the same image.
- `Sources/KrakenImage/RemoteImage/`: the `RemoteImage` view, its public phases, its default content and the modifier that sets the loader. `RemoteImageModel` has the state of a load and does not import SwiftUI, so tests need no view.
- `Sources/KrakenImage/Resources/`: the texts in English and Spanish. Use `Localizable.strings`, because `swift build` does not compile string catalogs. Each new text needs both languages.
- `Sources/KrakenImage/Previews/`: previews, with a fake loader and an image drawn in code. Each file is inside `#if DEBUG`, so it does not ship in release builds.
- No public type is called `KrakenImage`: it would hide the module's name, and an app with its own `RemoteImage` needs to write `KrakenImage.RemoteImage`.
- `Tests/KrakenImageTests/`: Swift Testing tests, in the same folders as the sources.
- `Tests/KrakenImageTests/Helpers/`:
  - `URLProtocolStub` answers the requests of a test session, so no test uses the network. Each test gets its own URL, because tests run in parallel.
  - `ImageDataLoaderSpy` keeps each request waiting until the test completes it.
  - `TaskExecutorSpy` counts the work that runs outside every actor. Tests with it need macOS 15 or later.
  - `HostedView` puts a SwiftUI view in a window that never shows, so its tasks and buttons work. The tests that use it run only on macOS.

## Project commands

Run the commands from the repo root.

- Platform: ios
- Build: `swift build`
  - It compiles only the macOS code. Before each PR, also build for iOS: `xcodebuild build -scheme KrakenImage -destination 'generic/platform=iOS Simulator'`. For the other platforms, change `iOS` to `tvOS`, `watchOS` or `visionOS`.
- Fast tests: `swift test`
- Slow tests: none
- Skip tests for: `README.md`, `AGENTS.md`, `LICENSE`, `.github/**`
- Format: `base="$(git merge-base main HEAD)" && { git diff --name-only -z --diff-filter=d "$base" -- '*.swift'; git ls-files -z --others --exclude-standard -- '*.swift'; } | xargs -0 ../../scripts/swift-format.sh`
  - It uses Atelier's script, so it works only when the repo is in Atelier's `repositories/`.
- Tickets: plane, project KIMG
- CI: none
  - Run the build and the tests locally before each merge.
