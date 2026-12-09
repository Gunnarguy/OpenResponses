# OpenResponses 3.2 release notes

| Platform | Build | Review submission | State |
| --- | --- | --- | --- |
| iPhone and iPad | 59, Xcode Cloud run 59 of commit `6a55ab3` | bae8e6af, submitted 2026-12-01 12:28 PST | Live: `READY_FOR_SALE`, released 2026-12-02 |
| Mac (native macOS) | 61, Xcode Cloud run 61 of commit `6a55ab3` (run 60 failed at "Preparing build for App Store Connect"; build number 60 had been used by the local 3.1 upload) | 2b6b8399, submitted 2026-12-01 12:29 PST | Live: `READY_FOR_SALE`, released 2026-12-02 |

Both releases show `currentVersionReleaseDate` 2026-12-02T16:23:51Z in the iTunes lookup (read 2026-12-09). The What's New text is [release_notes.txt](../fastlane/metadata/en-US/release_notes.txt) for iPhone and iPad and [metadata_mac/release_notes.txt](../fastlane/metadata_mac/release_notes.txt) for the Mac, as they read when 3.2 was submitted (git `6a55ab3`). The details and their tests are in [CHANGELOG.md](../CHANGELOG.md) under 3.2.

## What changed

| Change | Platforms | Where |
| --- | --- | --- |
| Web page previews can be turned off ([issue #78](https://github.com/Gunnarguy/OpenResponses/issues/78)): Settings → Tools → Search → Web page previews, on by default. Off, links stay in the answer's text and the pages aren't loaded under it | iPhone, iPad, Mac | `WebPagePreviews` in `WebContentView.swift`, gate in `MessageBubbleView` |
| Take Photo removed from the Mac's attachment menu (it only opened "Camera not available") | Mac | `ChatInputView` |
| The code shared with the native Mac app (about 60 app files since `3c59e7f`): iOS build 57 was archived before the native macOS work | iPhone, iPad | `6c062a6` and after |

No new permissions and no new purchase. OpenResponses Pro (approved with 3.1) is unchanged.

## Verification

| Check | Result |
| --- | --- |
| GitHub CI run 46733804332 on `6a55ab3` | Build & Test, Docs Check, Lint and Security Scan passed; 412 tests, 4 skipped, 0 failures |
| Xcode Cloud | iOS run 59 and Mac run 61 succeeded; both builds `VALID` |
| On a device | Not done before submission: the app has no TestFlight group, so neither build could be installed from TestFlight |
