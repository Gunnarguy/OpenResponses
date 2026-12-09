# Current State

Updated: 2026-12-09
Branch/worktree: main in the repo root. HEAD 1a94f49; the 3 handoff commits e97f137, 76ebf07, 1a94f49 (all `[ci skip]`) are local and not pushed. Untracked `.codex/config.toml` is an earlier session's; leave it.
Last verified commit: 66bfbb2 (model lock: 427 unit tests, 0 failures; macOS build succeeded; UI tests 7 of 7)

## Objective
Release 3.3 (Ask Before Switching Models) on iPhone, iPad and Mac. Gunnar created 3.3 in App Store Connect on 2026-12-09: iOS 6b1ca6e8-d337-43b1-84e7-26eb3b2ab8f1, macOS 04a57441-ae01-4ee9-ad6a-102714547b4b, PREPARE_FOR_SUBMISSION, release after approval. No 3.3 build exists yet: it needs a push to main without `[ci skip]`, which only Gunnar can approve.

## Status
- 3.2 live on both platforms since 2026-12-02 (iTunes lookup `currentVersionReleaseDate` 2026-12-02T16:23:51Z); iOS build 59, Mac build 61. Close-out done 2026-12-09 except the GitHub release v3.2 (needs his word).
- Done 2026-12-09, uncommitted at the time of writing: MARKETING_VERSION 3.3 (4 lines); `scripts/asc/release.py` points at both 3.3 versions; 3.3 What's New (`fastlane/metadata/en-US/release_notes.txt`, `fastlane/metadata_mac/release_notes.txt`, the same text) and reviewer notes (`fastlane/metadata/review_information/notes.txt` 3946 chars, `fastlane/metadata_mac/review_notes.txt` 3991 chars) written AND set on both 3.3 versions in App Store Connect, read back equal; CHANGELOG 3.2 dated and 3.3 marketing line; new `docs/ReleaseNotes_3.2.0.md`; README (Version 3.2 section, 3.3 next, docs table), ROADMAP (Now, 3.3, 3.2), SECURITY versions table, APP_STORE update line, PRIVACY item 7 (what the lock stores), `docs/model-catalog.md` (the lock), ARCHITECTURE header and the `repository` codemap slice.
- Notion: 3.2 Release row 42949a74d54f81c7a532ff2de04047d1 Completed, Shipped On App Store, Completed 2026-12-02; App Store added to the three other v3.2 rows; new rows "Bump MARKETING_VERSION to 3.3 ..." (Completed) and "Release 3.3: iOS and Mac builds" (To Do); the model lock row 42c49a74d54f813bb206d7495094cdaf stays In Progress until seen on a device.
- The model lock (commit 66bfbb2): Settings > Model & Reasoning > Ask Before Switching Models, off by default; Keep Using while OpenAI still lists the model and the app knows its settings. Details in CHANGELOG 3.3.
- Reply to the user who asked (Laura) is in the session scratchpad, not sent; Gunnar sends it.

## Active Constraints
- Saved presets decode with synthesized Codable via try?; never add a non-optional Prompt property.
- Every push to main starts Xcode Cloud archives (iOS "Default", macOS "Mac Release") and GitHub CI; `[ci skip]` for docs-only. Push only at Gunnar's word. No attribution trailers. Wrap git in gtimeout 60.
- The test target lists files in project.pbxproj: new tests go into existing files. The 14 lock tests are an `extension ChatViewModelLifecycleTests` at the end of `OpenResponsesTests/ChatViewModelLifecycleTests.swift`. GPT-6 sends go through the turn runner, not that file's mock, so those tests check `messages` instead of `api.chatRequests`.
- Never run unit tests on an "OpenResponses demo" simulator. No OpenResponses simulator exists: the test simulator and both build folders were deleted 2026-12-03 at Gunnar's word ("can delete the sims and stuff"). Recreate with `xcrun simctl create "OpenResponses tests" "iPhone 18 Pro" com.apple.CoreSimulator.SimRuntime.iOS-27-0`; the first build after that is a clean one.
- Disk 10 GiB free on 2026-12-03 (LOW). Build with `-derivedDataPath /private/tmp/openresponses-derived` through `~/.agents/bin/buildlock`.
- `scripts/codemap.py` ran in place fine on 2026-12-03 (earlier it hung on iCloud-evicted files; use a copy outside ~/Documents if it hangs).

## Working Set
- `OpenResponses/Features/Chat/ViewModels/ChatViewModel+ModelLock.swift` (new, untracked): `ModelLock`, `ModelSwitchRequest`, hold, approve, keep, decline.
- `ChatViewModel.swift` (pendingModelSwitch, send hold, migrate guard, listed IDs, browser setting at launch), `ChatView.swift` (onSend, alert), `ChatStatusBar.swift` (badge), `ModelConfigurationView.swift` (toggle), `SettingsHomeView.swift` (search entry), `ModelCompatibilityService.swift` (getCapabilities split), `ModelCatalogStore.swift` (`shutdownDate(for:)`).
- `docs/ai/codemap/features/models.json` (lock nodes and edges) and 23 refreshed slices; `CHANGELOG.md`.

## Verification
- 2026-12-03, `buildlock -- xcodebuild test ... -destination "id=A0159605-A469-4070-9B5A-C98E22D07967" -derivedDataPath /private/tmp/openresponses-derived -only-testing:OpenResponsesTests` -> "Executed 427 tests, with 3 tests skipped and 0 failures", ** TEST SUCCEEDED **; all 14 lock tests passed [test_verified].
- 2026-12-03, `xcodebuild build -destination 'platform=macOS'` -> ** BUILD SUCCEEDED ** [build_verified].
- 2026-12-03, `bash scripts/ui_tests.sh` -> "Executed 7 tests, with 0 failures" [test_verified]. (The run before it failed once on `testChatScreenPassesTheAccessibilityAudit`: "Audit failed to complete in time", a timeout; it passed on the rerun.)
- 2026-12-03, `python3 scripts/codemap.py check` -> 28 slices, 0 errors, 0 warnings.

## Blockers / Unknowns
- Not seen running: the alert, the held draft, Keep Using and the badge, on iPhone or Mac. An alert with four buttons on macOS is untested by eye.
- Not covered: OpenAI repointing a plain name (gpt-6.1-sol) to a newer snapshot; the response's `model` field names the snapshot that answered, so a later version could warn when it changes. The Ask OpenResponses shortcut sends a preset's model as saved, with no lock.

## Exact Next Action
At Gunnar's word, commit the 2026-12-09 release-prep files (leave `.codex/config.toml`) without `[ci skip]` and push main. That starts Xcode Cloud runs for iOS ("Default") and macOS ("Mac Release"); the next run numbers (62 and up) become the 3.3 build numbers. When both builds are VALID: `zsh -ic "python3 release.py attach --go"` and `zsh -ic "python3 release.py attach --go --mac"` from `scripts/asc`, then `submit --go` for each, at his word. Before submitting, try the lock on a device (Settings > Model & Reasoning > Ask Before Switching Models, a retired model selected, then send).
