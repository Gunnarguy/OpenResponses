# Current State

Updated: 2026-12-19
Branch/worktree: main in the repo root. The Pro features are committed in 47bf359, pushed 2026-12-19 at Gunnar's word ("push it"), with this handoff on top; that push starts the Xcode Cloud 3.3 archives and GitHub CI. Untracked `.codex/config.toml` is an earlier session's; leave it.
Last verified commit: 667ddb9 (GitHub CI run 48386177832: 426 tests, 4 skipped, 0 failures; Xcode Cloud iOS build 63 and Mac build 62 VALID, now superseded by the Pro code)

## Objective
Release 3.3 on iPhone, iPad and Mac with three features: Ask Before Switching Models (committed, 66bfbb2), and two Pro features Gunnar added on 2026-12-18 ("Add both to 3.3", relayed by the ASCDash session local_b1c1eaef, which wrote the first draft): a promoted In-App Purchase (StoreKit `PurchaseIntent` in `ProStore`) and a one-time Pro line in the chat (`ProTipService`, shown on the 3rd clean answer). 3.3 needs new builds after the Pro code lands and after the themed screenshots (`docs/store-screenshots-plan.md`, waiting for his "go"; screenshots lock once a version is submitted). Context: the first Pro purchase was 2026-12-14.

## Status
- 3.2 live on both platforms since 2026-12-02; iOS build 59, Mac build 61. Only the GitHub release v3.2 is left (needs his word).
- 3.3 prep pushed in 667ddb9: MARKETING_VERSION 3.3, `scripts/asc/release.py` on the 3.3 versions (iOS 6b1ca6e8, macOS 04a57441), What's New and reviewer notes set on App Store Connect and read back equal. What's New covers only the model lock; it does not mention the Pro features yet.
- Pro features, committed in 47bf359, built and tested 2026-12-18:
  - `ProStore.swift`: `PurchaseIntent.intents` listener, `IntentAction` (ignore, alreadyUnlocked, hold, purchase), `receive`, `resumeHeldPurchase`, `complete`. Onboarding is read after `refresh()`. The purchase step is `completePurchase` (defaults to `purchase(options:)`, as Apple's article says); tests replace it because the real App Store sheet never returns in a test host (it stalled a run 45 minutes).
  - `ProTipService.swift` (new): counts clean answers, shows once, `proTip.disabled` opt-out (UI tests pass `-proTip.disabled YES`; the screenshot plan says to set it).
  - `ContentView.swift`: tip counting after each turn (`ratingPending` includes "app not active"); `.onboardingCompleted` resumes a held purchase.
  - `ChatView.swift`: `proTipLine` (See Pro `proTip.open`, Close `proTip.close`, 44 pt target, label "Close the Pro note"); `import StoreKit` for `displayPrice`.
  - Tests at the end of `OpenResponsesTests/OpenAIServiceTests.swift`: `ProPurchaseIntentTests` (2), `ProTipServiceTests` (5).
  - CHANGELOG 3.3 bullets, `docs/pro-purchase.md` "Where the app mentions Pro (3.3)", codemap `pro-purchase` slice.
- Notion: new row "Pro on the App Store page and one Pro line in the chat" (43a49a74d54f81e39538f6824b63ba88), In Progress, v3.3. Model lock row 42c49a74d54f813bb206d7495094cdaf In Progress until seen on a device. "Release 3.3: iOS and Mac builds" To Do.

## Active Constraints
- Saved presets decode with synthesized Codable via try?; never add a non-optional Prompt property.
- Every push to main starts Xcode Cloud archives (iOS "Default", macOS "Mac Release") and GitHub CI; `[ci skip]` for docs-only. Push only at Gunnar's word. No attribution trailers. Wrap git in gtimeout 60.
- The test target lists files in project.pbxproj: new tests go into existing files.
- Never run unit tests on an "OpenResponses demo" simulator. Test simulator: "OpenResponses tests" BB31382E-BAA6-4A61-92FE-E524312A4ADA (iPhone 17, iOS 27.0), created 2026-12-18 by this session.
- Disk 4 GiB free on 2026-12-18 (LOW, 12 GiB swap). Build folders of this session: `/private/tmp/openresponses-derived`, `/private/tmp/openresponses-derived-mac`, `${TMPDIR}openresponses-derived` (about 1.1 GB together). Delete them and the simulator when the work is done.
- Not approved: turning the promotion on in App Store Connect (promotional image, App Store Promotions), the screenshots, new builds, submitting 3.3.

## Verification
- 2026-12-18, `buildlock -- xcodebuild test ... -destination "id=BB31382E-..." -derivedDataPath /private/tmp/openresponses-derived -only-testing:OpenResponsesTests` -> "Executed 434 tests, with 5 tests skipped and 0 failures", ** TEST SUCCEEDED ** [test_verified]. 6 of 7 Pro tests passed; the held-purchase test and the older `testPurchaseUnlocksAndRefundLocksAgain` skipped because this test host sees no StoreKit test transactions. GitHub CI runs both with `REQUIRE_STOREKIT=1`, where a skip is a failure.
- 2026-12-18, `xcodebuild build -destination 'platform=macOS'` -> ** BUILD SUCCEEDED ** [build_verified].
- 2026-12-18, `bash scripts/ui_tests.sh` -> 6 of 7 passed; `testChatScreenPassesTheAccessibilityAudit` failed twice on audit infrastructure errors ("Invalid target app", then "Audit failed to complete in time"). Run alone after `simctl uninstall` -> "Executed 1 test, with 0 failures" [test_verified]. Run alone without the uninstall, it failed on "Contrast failed" for the sent bubble "Hello from the UI test" left by another test: a sent message bubble fails the contrast audit. That is older code, not the Pro change, and nothing covers it, because the chat audit runs on an empty chat.
- 2026-12-18, `python3 scripts/codemap.py check` -> 28 slices, 0 errors, 0 warnings.

## Blockers / Unknowns
- Model lock not seen running on iPhone or Mac (the alert, held draft, Keep Using, badge).
- Pro, not seen on a device: the App Store to app hand-off, a held purchase completing after onboarding, the chat line. Open questions from review: whether the result sheet can be hidden by the Explore welcome sheet on a fresh install; whether StoreKit redelivers a held intent after a quit; whether intents arriving before `start()` are buffered; two intents at once can race `isWorking` (no double charge).
- The iOS line reads "Ask OpenResponses from Siri, or share into it from any app with OpenResponses Pro, ..." and may read as if Pro covers only sharing. ASCDash's wording; Gunnar decides.

- Sent-bubble contrast: side session local_8fa0f76e works on branch `agent/silly-lehmann-5519ae` in its own worktree (darker blue, uncommitted there). It asked to create a manual Xcode Cloud test workflow and push its branch; not approved. Merge into main only at Gunnar's word.

## Exact Next Action
Read the GitHub CI run and the Xcode Cloud iOS and Mac builds for the pushed head (CI runs the StoreKit tests with `REQUIRE_STOREKIT=1`). Then the screenshot "go", the promotion in App Store Connect, and submitting 3.3 all wait for Gunnar.
