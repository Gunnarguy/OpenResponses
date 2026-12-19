# Current State

Updated: 2026-12-19 (after the overnight 3.3 run)
Branch/worktree: main in the repo root, pushed. Untracked `.codex/config.toml` is an earlier session's; leave it.
Last verified commit: 2e17e3f (docs only on top of 89bf5e7: unit tests 451, 2 skipped, 0 failures on that tree, local, 2026-12-19; Xcode Cloud run 72 passed every UI test on the same tree as 18f4866; codemap 28 slices, 0 errors, 0 warnings; Mac Debug build `xcodebuild build -destination platform=macOS` BUILD SUCCEEDED on 2e17e3f). The submitted 3.3 builds are from 0468ed7.

## Objective

Release 3.3 on iPhone, iPad and Mac. Both versions are Waiting for Review since 2026-12-19. Next: watch App Review, then close out 3.3 (CHANGELOG date, release notes doc, Notion, GitHub release) The contrast fix ships in the next version.

## Status

| Item | State on 2026-12-19 |
|---|---|
| iOS 3.3 | WAITING_FOR_REVIEW, build 69 (Xcode Cloud run 69, commit 0468ed7), submission 9811bbf0 |
| Mac 3.3 | WAITING_FOR_REVIEW, build 70 (run 70, commit 0468ed7), submission 98264d6b |
| Pro purchase version 2 (4abfabe4, 1024x1024 promotional image) | WAITING_FOR_REVIEW, item in the iOS submission |
| Promoted purchase a3d8a0b5 | IN_REVIEW, visible to all users |
| Screenshots | 23 composed images on iPhone 6.9 inch (8), 6.5 inch (8), iPad 12.9 inch (7), all COMPLETE. Mac keeps 4 plain captures |
| Listing text and reviewer notes | Set on iOS and Mac, read back equal, mirrored in `fastlane/` |
| main | 0468ed7 (3.3 code), 0f87007 (listing mirror), 89bf5e7 (contrast merge, `[ci skip]`), all pushed |
| GitHub release v3.2 | Published |

What 3.3 contains: Ask Before Switching Models; promoted In-App Purchase and one Pro line in the chat; GPT-6.3 Astra in the catalog with no pro mode and no Ultrafast; Pro-only estimated cost per answer and conversation (`ModelPricing`); Get Last Answer shortcut (needs an unlocked device); locked share sheet and locked Ask shortcut queue the Pro page; new paywall and Settings copy; the lock alert's shutdown day read in UTC.

Not in builds 69 and 70: the sent-message contrast fix (merged in 89bf5e7 after the submission). Gunnar decided on 2026-12-19: "ship it in the next version", so 3.3 stays in review as submitted. User bubble `#0066D6`, `Color.accessibleTint`, `Color.chipBackground`, DEBUG launch argument `-uiTest.colorScheme light|dark`.

## Open on 2026-12-19: Mac alert has no Cancel, Mac screenshots wait

- Defect in the submitted Mac build 70 [measured, screenshot]: the retirement alert (`ChatView.swift:130`, four buttons when `request.canKeep`) shows Keep Using, Switch and Send and Switch Only on macOS and no Cancel. Its text still says "Cancel keeps your message in the box". Whether Escape cancels was not checked. iPhone and iPad show all four.
- Five Mac screenshots (2880x1800) are composed in `~/ASC/openresponses-3.3-assets/APP_DESKTOP/` and not uploaded: Mac 3.3 is Waiting for Review. Screenshot 1 shows the alert without Cancel; 5 is the Settings window scaled up.
- `scripts/screenshots/mac_capture.sh` now passes `--screenshot YES` (a bare `--screenshot` left the scene id over and AppKit took it as a file to open, so no window opened) and takes `OPENFLAGS=""` to launch in front (`open -g` shows only the menu bar). Run it from the Terminal panel with `OPENFLAGS="" POS="180, 120"`. A sheet or alert is already inside the main window's capture, so use `.w1.png` as `mac-<scene>.png`; for workbench use `.w2.png`.
- `scripts/asc/screenshots.py` reads only the iOS version id; it needs a `--mac` switch before a Mac upload.
- Waiting on Gunnar: pull Mac 3.3 from review, fix Cancel, new builds, recapture screenshot 1, upload, resubmit; or leave the Mac as submitted.
- Mac Debug build folder `/private/tmp/openresponses-derived-mac` (332 MB) is kept for a recapture; delete it when the Mac screenshots are settled.

## Active Constraints

- Push only at Gunnar's word in the conversation. The 2026-12-19 overnight approvals (push main, merge the contrast fix, screenshots, listing text, Pro promotion, submit 3.3) are used up.
- A push to main without `[ci skip]` starts Xcode Cloud archives for iOS and Mac. Do not push without it while 3.3 is in review unless a new build is wanted.
- Price stays USD 4.99. Nothing free moves behind Pro.
- No co-author trailers. Never print a credential. Run App Store Connect scripts through `zsh -ic` after reading `~/ASC/API_ACCESS.md`.
- Gunnar asked the contrast session to stop local simulator runs because of RAM. Prefer the Xcode Cloud workflow "Tests (manual)" (c53fb659, starts only manually or through the API) for long test runs.

## Verification

- Unit: 451 tests, 5 skipped, 0 failures on the tree that became 0468ed7; 451, 2 skipped, 0 failures on the tree of 89bf5e7. [test_verified]
- UI: 7 of 7 locally before the review fixes; every UI test passed in Xcode Cloud run 72 on 18f4866, including the sent-message audit in light and dark. [test_verified]
- GitHub CI on 0468ed7: success. Xcode Cloud runs 69 and 70: SUCCEEDED. Run 70 was the first macOS compile of the overnight code. [build_verified]
- In Xcode Cloud test runs 4 tests fail because they read files from the source tree (`testFeatureCopy`, the two StoreKit tests, `testEveryCatalogModelHasAPrice`). They pass locally. Not a regression.
- `ProAccessTests.testPurchaseUnlocksAndRefundLocksAgain` failed once locally on a loaded machine (30 s wait) and passed on the next two runs. Treated as timing.

## Blockers / Unknowns

- No live request to gpt-6.3-astra (no key on this Mac). The fix covers a preset in pro mode only; if the request Gunnar saw fail was not in pro mode, the cause is open. Notion row "GPT-6.3 Astra: one live request on a device".
- Nothing from 3.3 was seen on a device: the lock alert, the Pro hand-off from the App Store, the chat line, the cost line, Get Last Answer.
- Open from review: whether the Explore welcome sheet can hide the Pro result sheet on a fresh install; whether StoreKit redelivers a held intent after a quit; whether intents before `start()` are buffered; two intents at once can race `isWorking` (no double charge); on the Mac two windows bind a sheet to `proStore.paywall`.
- Cost estimate limits (stated in the footnote): Standard rates only; a multi-request answer is priced as one request, so the long-context rate can trip and 12-hour cache writes are priced at the 30-minute rate.
- An Ask About Clipboard shortcut was written and removed: a background clipboard read could not be proven without a device.
- About 5 hours of the night (03:15 to 08:02 PST) nothing ran; cause not confirmed.

## For Gunnar to decide

- Subtitle proposal "GPT API Playground, Your Key" (not applied).
- Screenshot headlines are the drafts in `docs/store-screenshots-plan.md`; screenshot 5's subline still says "GPT-6.2 Sol and Astra".
- Price: hold USD 4.99, revisit 60 days after 3.3 (66 downloads and 1 purchase in 25 days).

## Where things are

- Release steps: `scripts/asc/release.py` (status, wait, attach, submit; `--mac`). Screenshots: `scripts/asc/screenshots.py` (state, backup, replace) and `scripts/screenshots/`.
- Composed screenshots, the promotional image and the 22 replaced listing screenshots: `~/ASC/openresponses-3.3-assets/`.
- Roadmap: Notion, through the `notion-roadmap` skill. Row "Release 3.3: iOS and Mac builds" is In Progress and closes when both versions read READY_FOR_SALE.
- The "OpenResponses tests" simulator and the test build folders were deleted on 2026-12-19 to free disk. Recreate before running `## Verify`: `xcrun simctl create "OpenResponses tests" "iPhone 17"`.

## Exact Next Action

First get Gunnar's answer on the Mac question above. Then: Run `zsh -ic 'python3 scripts/asc/release.py status'` and the same with `--mac`. When both read READY_FOR_SALE: date the 3.3 entry in `CHANGELOG.md`, write `docs/ReleaseNotes_3.3.0.md`, mark the Notion rows shipped, publish GitHub release v3.3, and bump `MARKETING_VERSION` only after both platforms leave review.
