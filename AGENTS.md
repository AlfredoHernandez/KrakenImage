# KrakenImage

Open source Swift package that will load web images in SwiftUI. For now it only downloads the image's data: the view, decoding and caching are not built yet. Swift 6 language mode, no dependencies. iOS 17, macOS 14, tvOS 17, watchOS 10 and visionOS 1, and later.

## Git

- Branch names use the `feature/`, `fix/`, `chore/` or `docs/` prefix.
- PR titles start with the ticket, such as `[KIMG-1]`. Commit subjects have no ticket prefix.
- The package has no version tags yet. Tagging is a release: ask first.

## Map

- `Sources/KrakenImage/Loading/`: the `ImageDataLoader` protocol, its `URLSession` implementation and the errors that it throws.
- `Tests/KrakenImageTests/`: Swift Testing tests, in the same folders as the sources.
- `Tests/KrakenImageTests/Helpers/`: `URLProtocolStub`, which answers the requests of a test session, so no test uses the network. Each test gets its own URL, because tests run in parallel.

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
