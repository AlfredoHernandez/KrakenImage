# KrakenImage

Open source Swift package that loads and shows web images in SwiftUI, with the `RemoteImage` view. It decodes each image at a size that covers the view, or its `targetSize`, and keeps it in memory. With content of your own and no `targetSize`, the image has its full size. The default loader has its own `URLSession`, with an HTTP cache on disk. It never imports UIKit or AppKit. Swift 6 language mode, no dependencies. iOS 17, macOS 14, tvOS 17, watchOS 10 and visionOS 1, and later.

## Git

- Branch names use the `feature/`, `fix/`, `chore/` or `docs/` prefix.
- PR titles start with the ticket, such as `[KIMG-1]`. Commit subjects have no ticket prefix.
- Tagging is a release: ask first. A tag is the version alone, such as `0.1.0`, on the squash commit of the release PR on `main`. There is no store. The version lives in `CHANGELOG.md` and in the installation section of `README.md`.
- Before 1.0.0, a minor version can break the API and a patch version only has fixes. 1.0.0 waits until the package was tried on a real iPhone.

## Map

- `Sources/KrakenImage/Loading/`: the `ImageDataLoader` protocol, its `URLSession` implementation, `ImageDecoder`, which turns data into an image with ImageIO, and the errors that they throw. `LimitedDownload` stops a download that passes the limit of its loader. `ImageRequest` is what a view asks for: a URL and a target size in pixels. `ImagePipeline` joins a loader with a cache and is the way to load an image or to find a cached one. `ImagePrefetcher` loads a list of images through it, two at a time. `SampleImageDataLoader`, for the previews and tests of apps, draws its image in code and ships in release builds too.
- `Sources/KrakenImage/Caching/`: the public `ImageCache` and its parts. `ImageStore` has the images in memory, only the largest one that loaded for each cache key of the loader, and the loads that run now, which `SharedTasks` shares between callers. To clear the cache, `ImageCache` replaces the store. `StoredResponses` decides when a download may use the HTTP cache, and removes from it what failed or was requested before a clear or a removal. With `ImageCache.diskLifetime`, `DiskLifetime` gives each file a date of its own, and `URLSessionImageDataLoader` stores the file and asks the server if it changed, with the session that has no cache. The session with the cache could replace the dated file with its own response. Each key has the loader, so different loaders never share images.
- `Sources/KrakenImage/RemoteImage/`: the `RemoteImage` view, its public phases, its default content and the modifiers that set the loader, turn off the cache and prefetch images. A view that loads images makes its requests with `ImageLoadingEnvironment`, so that all of them use the same cache keys. `RemoteImageModel` has the state of a load and does not import SwiftUI, so tests need no view. It loads again when `ConnectionMonitor` says that a lost connection returned, also during the load. With `ImageCache.retryFailedImages()`, the views see a new count in `FailedImageRetries`, and each one that failed loads again. `ImageAnimator` plays the frames of an animated image, which `AnimationFrameDecoder` decodes one at a time from the data that `ImageAnimation` keeps.
- `Sources/KrakenImage/Resources/`: the texts in English and Spanish. Use `Localizable.strings`, because `swift build` does not compile string catalogs. Each new text needs both languages. `PrivacyInfo.xcprivacy` is the privacy manifest: add there any API of Apple's "required reason" list that the code starts to use, such as `UserDefaults`.
- `Sources/KrakenImage/Previews/`: previews, which use `SampleImageDataLoader`. Each file is inside `#if DEBUG`, so it does not ship in release builds.
- No public type is called `KrakenImage`: it would hide the module's name, and an app with its own `RemoteImage` needs to write `KrakenImage.RemoteImage`.
- `Tests/KrakenImageTests/`: Swift Testing tests, in the same folders as the sources.
- `Tests/KrakenImageTests/Helpers/`:
  - `URLProtocolStub` answers the requests of a test session, so no test uses the network. Each test gets its own URL, because tests run in parallel.
  - `ImageDataLoaderSpy` keeps each request waiting until the test completes it.
  - `ImageMemoryCacheFake` keeps every image. Use it, through `ImageCache()`, and never load through `ImageCache.shared`, because `NSCache` can lose images during a test.
  - `DiskCacheFolder` has a real `URLCache` in a temporary folder.
  - `startWaiting` gives a `TestTask`. Use it instead of `Task`: a test that waits for `Task.value` hangs when the task never ends, instead of failing at its time limit.
  - `TaskExecutorSpy` counts the work that runs outside every actor. Tests with it need macOS 15 or later.
  - `TestClock` moves only when the test advances it. A view gets it with `\.imageAnimationClock`.
  - `HostedView` puts a SwiftUI view in a window that never shows, so its tasks and buttons work. `HostedScreen` adds values that the test can change. The tests that use them run only on macOS.
- `Tests/KrakenImageTests/Fixtures/`: HEIC images for tests. Never encode HEIC in a test: `TestImage.storedHEIC` says why.
- `Sources/KrakenImage/Documentation.docc/`: the DocC catalog. `KrakenImage.md` is its first page and groups every public symbol in topics, so add each new one there. The articles are `GettingStarted.md` and `CachingAndLoaders.md`. Links to the `View` modifiers start with `SwiftUICore/View/`.
- `.spi.yml`: tells the Swift Package Index to build and host the documentation.
- `README.md`, `CHANGELOG.md`, `CONTRIBUTING.md` and `SECURITY.md`: for people who use the package or want to help, who do not have Atelier. `docs/images/` has the logo and the screenshots of the README. The kraken of `logo.svg` is also in `Example/KrakenImageExample/AppIcon.icon`, the icon of the example app in Icon Composer's format: change both together.
- `Example/`: an iPhone, iPad and Mac app that uses the package from this folder, to teach it in short lessons and to try changes. It is not part of the package. Xcode syncs its folder, so a new file needs no change in the project. `Lesson` has the title and the text of each lesson, and each one has its own folder with its screen. `Shared/` has the photos and `LessonPage`, the layout of every lesson: text, result and code. `Palette` has the brand colors, each one with a light and a dark value, and `oceanTheme()`, which every screen uses. Secondary text needs `Color.secondaryText`, because `.secondary` has too little contrast on the light page and at the top of the dark one. The code that a lesson shows is a string that nothing compiles, so change it when the public API changes. The previews use no network, except the ones of `LessonList`. `RetryScreen`, `OwnLoaderScreen` and `WithoutViewScreen` have no preview, because they would need the network. `Config.xcconfig` has the bundle ID, and an ignored `Local.xcconfig` can change it and set a team.

## Project commands

Run the commands from the repo root.

- Platform: ios
- Build: `swift build`
  - It compiles only the macOS code. Before each PR, also build for iOS: `xcodebuild build -scheme KrakenImage -destination 'generic/platform=iOS'`. For the other platforms, change `iOS` to `tvOS`, `watchOS` or `visionOS`.
  - The example app: `xcodebuild build -project Example/KrakenImageExample.xcodeproj -scheme KrakenImageExample -destination 'generic/platform=iOS Simulator'`, and again with `-destination 'platform=macOS'`. Build both when the example or the public API changes.
  - The documentation: `xcodebuild docbuild -scheme KrakenImage -destination 'generic/platform=iOS'`. Build it when the catalog or the public API changes. A link that does not resolve is a warning in its log.
- Fast tests: `swift test`
- Slow tests: none
- Skip tests for: `README.md`, `AGENTS.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `.spi.yml`, `LICENSE`, `docs/images/**`, `.github/**`
- Format: `base="$(git merge-base main HEAD)" && { git diff --name-only -z --diff-filter=d "$base" -- '*.swift'; git ls-files -z --others --exclude-standard -- '*.swift'; } | xargs -0 ../../scripts/swift-format.sh`
  - It uses Atelier's script, so it works only when the repo is in Atelier's `repositories/`.
- Tickets: plane, project KIMG
- CI: github-actions
  - `.github/workflows/ci.yml` runs on `main` and on each PR: the tests on macOS with Xcode 26.0.1 and 26.6, and a build for each other platform. It has no Xcode 27, so run the checks with it on your Mac. The first PR of a new contributor waits until a maintainer approves the run.
