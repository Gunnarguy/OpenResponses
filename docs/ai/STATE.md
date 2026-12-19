# Current State

Updated: 2026-12-19 (after the overnight 3.3 run)
Branch/worktree: main in the repo root, pushed. Untracked `.codex/config.toml` is an earlier session's; leave it.
Last verified commit: 88400f6 (Mac Debug build `xcodebuild build -destination platform=macOS`: BUILD SUCCEEDED, and the Mac prompt seen with four buttons including Cancel, 2026-12-19; the new unit test `testTheModelSwitchPromptAlwaysOffersCancel` had not run when this was written: GitHub CI on 88400f6 is its first run; codemap 28 slices, 0 errors, 0 warnings). iOS build 69 in review is from 0468ed7.

## Objective

Release 3.3 on iPhone, iPad and Mac. Both versions are Waiting for Review since 2026-12-19. Next: watch App Review, then close out 3.3 (CHANGELOG date, release notes doc, Notion, GitHub release) The contrast fix ships in the next version.

## Status

| Item | State on 2026-12-19 |
|---|---|
| iOS 3.3 | WAITING_FOR_REVIEW, build 69 (Xcode Cloud run 69, commit 0468ed7), submission 9811bbf0 |
| Mac 3.3 | Pulled from review 2026-12-19 (DEVELOPER_REJECTED); waiting for build 74 from 88400f6, then resubmit |
| Pro purchase version 2 (4abfabe4, 1024x1024 promotional image) | WAITING_FOR_REVIEW, item in the iOS submission |
| Promoted purchase a3d8a0b5 | IN_REVIEW, visible to all users |
| Screenshots | 23 composed images on iPhone 6.9 inch (8), 6.5 inch (8), iPad 12.9 inch (7), all COMPLETE. Mac 5 composed images (2880x1800) |
| Listing text and reviewer notes | Set on iOS and Mac, read back equal, mirrored in `fastlane/` |
| main | 0468ed7 (3.3 code), 0f87007 (listing mirror), 89bf5e7 (contrast merge, `[ci skip]`), all pushed |
| GitHub release v3.2 | Published |

What 3.3 contains: Ask Before Switching Models; promoted In-App Purchase and one Pro line in the chat; GPT-6.3 Astra in the catalog with no pro mode and no Ultrafast; Pro-only estimated cost per answer and conversation (`ModelPricing`); Get Last Answer shortcut (needs an unlocked device); locked share sheet and locked Ask shortcut queue the Pro page; new paywall and Settings copy; the lock alert's shutdown day read in UTC.

Not in builds 69 and 70: the sent-message contrast fix (merged in 89bf5e7 after the submission). Gunnar decided on 2026-12-19: "ship it in the next version", so 3.3 stays in review as submitted. User bubble `#0066D6`, `Color.accessibleTint`, `Color.chipBackground`, DEBUG launch argument `-uiTest.colorScheme light|dark`.

## Open on 2026-12-19: Mac 3.3 pulled, fixed, waiting for build 74

- Gunnar said "Yes, do it" on 2026-12-19: pull Mac 3.3 from review, fix the missing Cancel, upload Mac screenshots, resubmit. iOS stays in review with build 69.
- Done: Mac submission 98264d6b cancelled (version DEVELOPER_REJECTED). Fix in 88400f6: on macOS the prompt is a sheet (`ModelSwitchSheet`) drawn from `ModelSwitchRequest.choices`, which always ends in Cancel; iPhone and iPad keep the alert. Pushed; Xcode Cloud run 73 (iOS, spare, do not attach) and run 74 (Mac) started. Build 74 also carries the contrast fix.
- Done: 5 Mac screenshots on the listing, all COMPLETE (`python3 scripts/asc/screenshots.py replace <dir> --mac --go`). The old 4, including a Pro page shot the new set lacks, are in `~/ASC/openresponses-3.3-assets/replaced-listing-screenshots/APP_DESKTOP/`.
- Not done: read GitHub CI on 88400f6 (must be green); when build 74 is VALID run `zsh -ic 'python3 release.py attach --mac --go'` and `submit --mac --go` in `scripts/asc`; then update CHANGELOG's 3.3 heading (Mac build number), README, ROADMAP, APP_STORE, ARCHITECTURE and the Notion release row; commit `scripts/asc/screenshots.py` (`--mac` switch, uncommitted) with `[ci skip]`.
- Mac capture: run `OPENFLAGS="" POS="180, 120" zsh scripts/screenshots/mac_capture.sh <dir> [scene ...]` from the Terminal panel. A sheet is already inside the main window's capture, so use `.w1.png` as `mac-<scene>.png`; for workbench use `.w2.png`.
- `/private/tmp/openresponses-derived-mac` (Mac Debug build) can be deleted once the Mac is resubmitted.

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

Finish the "Not done" list above (CI green, attach build 74, resubmit the Mac). Then run `zsh -ic 'python3 scripts/asc/release.py status'` and the same with `--mac`; when both read READY_FOR_SALE: date the 3.3 entry in `CHANGELOG.md`, write `docs/ReleaseNotes_3.3.0.md`, mark the Notion rows shipped, publish GitHub release v3.3, and bump `MARKETING_VERSION` only after both platforms leave review.
