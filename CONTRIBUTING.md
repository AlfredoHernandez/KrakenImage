# How to contribute

Bug reports, ideas and pull requests are welcome.

## Report a bug

For a security problem, read [Security](SECURITY.md) first. For any other bug, open a [GitHub issue](https://github.com/AlfredoHernandez/KrakenImage/issues) and search first, because it may be there already. Say:

- what you did, what you expected and what happened instead;
- the smallest code that shows the bug, and the image URL if it is public;
- the platform and its version, the Xcode version, and the version of KrakenImage that you use.

Leave out tokens and private URLs. For a large change, open an issue before you write the code, so that we can agree on it first.

## Build and test

You need a Mac with Xcode 26 or later. Fork and clone the repo, and run these commands from its root:

```bash
swift build
swift test
```

They use only the macOS code, so build for iOS too:

```bash
xcodebuild build -scheme KrakenImage -destination 'generic/platform=iOS'
```

For the other platforms, change `iOS` to `tvOS`, `watchOS` or `visionOS`. Xcode must have that platform installed.

If you change the documentation, build it and check that it gives no warnings:

```bash
xcodebuild docbuild -scheme KrakenImage -destination 'generic/platform=iOS'
```

## Try it in the example app

Open `Example/KrakenImageExample.xcodeproj` in Xcode, choose the `KrakenImageExample` scheme and a simulator or your Mac, and run. The app uses the package from your copy of the repo, so it shows your changes. To run it on your own device, read the [example's README](Example/README.md).

## Format

The style is in `.swiftformat` and `.swift-version`. With [SwiftFormat](https://github.com/nicklockwood/SwiftFormat) installed, format the files that you changed:

```bash
swiftformat Sources/KrakenImage/RemoteImage/RemoteImage.swift
```

It also adds the copyright header to new files.

## Rules for the code

- **Test first.** Write a test that fails, then the code. For a bug, the test shows the bug.
- **No network and no sleeps in tests.** Use the helpers in `Tests/KrakenImageTests/Helpers/`: `URLProtocolStub` answers requests, and `ImageDataLoaderSpy` keeps a load waiting until the test completes it.
- **No dependencies.**
- **No UIKit or AppKit in the package.** Use SwiftUI, Core Graphics and ImageIO, so that it works on every platform.
- **Texts in English and Spanish.** Add each new text to both `Localizable.strings` files in `Sources/KrakenImage/Resources/`.
- **Few comments.** Write one only for a reason or a contract that the code cannot show.

[AGENTS.md](AGENTS.md) describes the folders. Its `Format` command and its tickets are for the maintainer.

## Open a pull request

1. Create a branch from `main` with the prefix `feature/`, `fix/`, `chore/` or `docs/`, such as `fix/retry-button-size`.
2. Make small commits, each with one change. Start the subject with a verb, such as "Show the retry text inside lists".
3. If the change matters to apps that use the package, add it to `Unreleased` in [CHANGELOG.md](CHANGELOG.md).
4. Open the pull request against `main`. Say what changes and why, and how you checked it. For a change in how something looks, add a screenshot.

Write a plain title, like the subject of a commit. Titles that start with a ticket, such as `[KIMG-7]`, are for the maintainer.

The checks run on GitHub Actions. On your first pull request, they wait until a maintainer approves the run.

Your contribution is under the [MIT license](LICENSE) of the project.
