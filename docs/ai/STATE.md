# Current State

Updated: 2026-12-19
Branch/worktree: main in the repo root. The Pro features are committed in 47bf359, pushed 2026-12-19 at Gunnar's word ("push it"), with this handoff on top; that push starts the Xcode Cloud 3.3 archives and GitHub CI. Untracked `.codex/config.toml` is an earlier session's; leave it.
Last verified commit: 72194c6 (Xcode Cloud iOS run 64 and Mac run 65 SUCCEEDED on it 2026-12-19; GitHub CI was still running when read). The working tree on top of it is unverified work in progress by four subagents.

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
Wait for the subagents (Astra fix, screenshot mode and captures, Pro revenue changes: dead ends, paywall copy, conversation cost, two Shortcuts actions), then follow "Overnight queue" step 2: one full verify (`## Verify` in CLAUDE.md plus the Mac build), commit, merge the contrast branch if its audit passes, push.

## Overnight queue (2026-12-19, Gunnar asleep)
Approved by Gunnar 2026-12-19 (question card): push main as needed; merge the contrast fix once its audit passes; GitHub release v3.2 (done, tag v3.2 at 6a55ab3); upload new screenshots; edit 3.3 listing text; turn on the Pro promotion; submit 3.3. Astra: docs and unit tests only, no live call. Revenue: in-app Pro copy and placement, new Pro-only extras, store listing; price stays USD 4.99 (proposal only). Nothing free today moves behind Pro.
1. Subagents running: GPT-6.3 Astra fix; DEBUG screenshot mode, composer and captures (output in the session scratchpad `shots/`); read-only revenue audit.
2. Then: implement the revenue picks, one full verify (unit, UI, Mac build, codemap), commit, merge `agent/silly-lehmann-5519ae` if its audit passes, push (new Xcode Cloud builds; runs 64 and 65 of 72194c6 succeeded but are superseded).
3. App Store Connect: upload screenshots (iPhone 6.7, 6.5, iPad 12.9; Mac only if captured), What's New and listing text, Pro promotion (new In-App Purchase version with en-US localization and a 1024 promotional image, `POST /v1/promotedPurchases`; currently no promoted purchase and no image; list the new version in `IAP_VERSIONS` in `scripts/asc/release.py`), attach the new builds, submit iOS and Mac.
4. Heartbeat cron 37fbbb14 every 20 minutes; delete it when done. Morning report leads with what finished.
5. Revenue audit result (2026-12-19): downloads are the limit (66 downloads, 1 purchase in 25 days). Listing drafts to apply: promotional text is stale ("New in 3.1"), keyword "playground" duplicates the subtitle; In-App Purchase description for the promotion: "Siri, Shortcuts, the share sheet and a 12-hour cache." (update if the extras ship). Price stays USD 4.99; revisit 60 days after 3.3.
6. State at 03:15 PST 2026-12-19, all uncommitted on top of 72194c6 (last verified commit: 72194c6):
   - GPT-6.3 Astra: catalog entry, `CurrentModelCatalog.proByVersion` (no `reasoning.mode: "pro"`, no Ultrafast for 6.3 and later unlisted models). 81 tests in `OpenAIAPIGapTests`, `ModelCatalogTests`, `OpenAIServiceTests`, 0 failures at 02:37 [test_verified]. No live call (no key here).
   - Pro: paywall queued from the locked share extension and Ask intent, new copy, Mac list without the share row, Settings search, estimated cost (`ModelPricing.swift`, prices read 2026-12-19), `GetLastAnswerIntent` (`AskAboutClipboardIntent` removed for 3.3 on 2026-12-19: a background clipboard read could not be proven on a device). `ProAccessTests`, `ProTipServiceTests`, `ProExtrasTests`: 25 tests, 0 failures at 02:38 [test_verified]. Mac build not run locally (disk).
   - Screenshot mode (DEBUG only, `ScreenshotMode.swift`, `ScreenshotScenes.swift`, `scripts/screenshots/`). Composed images: session scratchpad `shots/composed/` (iPhone 6.7 and 6.5: 8 each, iPad 12.9: 7; Mac not captured). Simulators "OpenResponses shots" 3999A4A8 and "OpenResponses shots iPad" DCEA54A6 (this session's).
   - Lock alert date fix: `ModelLock.formattedDate` formats in UTC (it showed the day before in Pacific time); test `testAShutdownDayReadsTheSameInEveryTimeZone`. Screenshot 1 must be recaptured after it.
   - Running: full unit and UI suites (`scratchpad/verify.sh`, logs `v-unit.log`, `v-ui.log`) and a read-only reviewer agent on the diff.
   - Next: fix what they find, `codemap.py refresh` then `check`, commit, push, recapture scene 1, upload screenshots, listing text, Pro promotion (image at scratchpad `promo/openresponses-pro-promo.png`, made by `scripts/screenshots/pro_promo_image.py`), attach new builds, submit. Contrast branch: cloud run 67 failed; merge only when its audit passes.
   - Disk hit 0 GiB at 02:29 (another session's OpenPhys build plus swap); this session's Mac build folders were deleted to recover. Keep one DerivedData folder.
