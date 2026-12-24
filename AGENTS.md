# KrakenImage

Swift package that downloads an image from a URL and shows it in a UIKit view, with a loading indicator and, when the load fails, a retry icon that has no tap action yet. iOS 13 and later.

## Git

- Branch names use the `feature/`, `fix/`, `chore/` or `docs/` prefix.
- Commit subjects have no ticket prefix.
- The package has no version tags yet. Tagging is a release: ask first. Apps cannot use a version tag while `KrakenNetwork` is a branch dependency: SwiftPM rejects it.

## Map

- `Sources/KrakenImage/Network Client/`: the public `KrakenImageDataLoader` protocol and its remote implementation, which uses `KrakenNetwork`.
- `Sources/KrakenImage/UIImageView/`: `KrakenImageBuilder`, the entry point that apps call, and the view and controller behind it.
- `Sources/KrakenImage/Helpers/`: small helpers, such as the decorator that delivers results on the main thread.
- `Tests/KrakenImageTests/`: XCTest tests. The snapshot tests are in `UIKit/KrakenImageViewTests.swift`, and their images in `UIKit/__Snapshots__/`.

`KrakenNetwork` follows its `main` branch, so a change there can break this package. `Package.resolved` holds the commit in use.

## Project commands

Run the commands from the repo root.

- Platform: ios
- Build: `xcodebuild build -scheme KrakenImage -destination 'generic/platform=iOS Simulator'`
  - `swift build` does not work: the package needs UIKit.
- Fast tests: `xcodebuild test -scheme KrakenImage -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0'`
  - It runs all the tests, also the snapshot tests.
  - Three tests in `UIKit/KrakenImageViewTests.swift` already fail on iOS 27.0: `test_load_doesNotRequestLoadImageFromRemoteOnInvalidURL`, `test_load_setsUIImageOnValidImageData` and `test_state_displaysRetryComponent_onFailedLoadedImage`. Any other failure is new. Delete this line when they pass.
- Slow tests: none
- Skip tests for: `README.md`, `AGENTS.md`, `LICENSE`, `.github/**`
- Format: `base="$(git merge-base main HEAD)" && { git diff --name-only -z --diff-filter=d "$base" -- '*.swift'; git ls-files -z --others --exclude-standard -- '*.swift'; } | xargs -0 ../../scripts/swift-format.sh`
  - It uses Atelier's script, so it works only when the repo is in Atelier's `repositories/`.
- Tickets: none
- CI: none
  - Run the build and the tests locally before each merge.
