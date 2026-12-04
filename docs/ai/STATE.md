# Current State

Updated: 2026-12-03
Branch/worktree: main in the repo root. HEAD 1a94f49; the 3 handoff commits e97f137, 76ebf07, 1a94f49 (all `[ci skip]`) are local and not pushed. Untracked `.codex/config.toml` is an earlier session's; leave it.
Last verified commit: 1a94f49 (no app code changed since 6a55ab3, the 3.2 build commit: GitHub CI run 46733804332, 412 tests, 4 skipped, 0 failures [test_verified])

## Objective
"Ask Before Switching Models" (a model lock) for 3.3, built 2026-12-03 at Gunnar's word ("go ahead and start building it", then "Yes, add it" for Keep Using). A user (Laura Smith, by email) asked whether the App Store version keeps a draft unsent until she approves sending it to a replacement model. 3.2 has none: `migrateRetiredModel` moves a preset off a retiring model on its own, with no notice. Code, tests, codemap and CHANGELOG are done and verified; NOTHING IS COMMITTED (Gunnar has not said commit). Not yet seen on a device.

## Status
- 3.2 is LIVE: iOS build 59 and Mac build 61 READY_FOR_SALE, read 2026-12-03 [measured]. The 3.2 close-out is NOT done (never answered): CHANGELOG 3.2 date, `docs/ReleaseNotes_3.2.0.md`, GitHub release v3.2 at 6a55ab3, Notion row 42949a74d54f81c7a532ff2de04047d1 to Completed plus App Store on the other v3.2 rows, MARKETING_VERSION 3.3 in all 4 pbxproj lines, 3.3 created in App Store Connect for iOS and macOS, `scripts/asc/release.py` ids. Each push needs his word.
- Model lock, what it does (CHANGELOG "3.3 — in development"):
  - Settings > Model & Reasoning > Ask Before Switching Models, off by default (UserDefaults `askBeforeSwitchingModels`, app-wide, not a Prompt field).
  - On: a retiring model stays (launch, model-list refresh, settings saves, Prompt Library); the chat bar marks it; a send is held before request validation with the draft left in the box; the alert lists the replacement and every other setting the switch changes; buttons Keep Using X (when offered), Switch and Send, Switch Only, Cancel. An approved switch adds "Switched from X to Y" to the chat.
  - Keep Using: offered when the account's last GET /models list has the model (`accountListedModelIDs`, written by `refreshAccountModels`) and any `shutdown_date` is ahead, and only when `ModelCompatibilityService.capabilitiesIgnoringRetirement` knows its settings, so the request keeps its tools and reasoning. `getCapabilities` returns them for a kept model (`ModelLock.isKeeping`). Kept models: `modelLockKeptModels`. Not keepable: gpt-5, gpt-5-pro, o3, o3-pro (no capability entry). Why: OpenAI gives at least 6 months' notice for GA models (deprecations page, read 2026-12-03), and the app moves presets as soon as a retirement is announced.
  - `loadActivePrompt` no longer turns the browser tool off for a retiring model while the lock holds it.
- Reply to the user, ready, not sent (Gunnar sends it): `/private/tmp/claude-501/-Users-gunnarhostetler-Documents-GitHub-OpenResponses/c6b8f00a-03ae-4c03-a7ea-0dd047a19d96/scratchpad/laura-reply.txt` (scratchpad; may be cleared on reboot). The 3.2 paragraphs were checked against 6a55ab3 by two reviewers; the last paragraph describes the new setting.
- Notion: v3.3 Target Release option added; row "Ask Before Switching Models (model lock)" https://app.notion.com/p/42c49a74d54f813bb206d7495094cdaf, In Progress, body updated with Keep Using.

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
Ask Gunnar whether to commit the model lock (the files under Working Set, the codemap and CHANGELOG; leave `.codex/config.toml`). Commit message names Laura's request and the verification lines above. Do not push without his word; a push without `[ci skip]` starts Xcode Cloud archives of 3.2-numbered builds, so do the 3.2 close-out (MARKETING_VERSION 3.3) before any non-skip push.
