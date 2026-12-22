# OpenResponses 3.3 release notes

| Platform | Build | Review submission | State |
| --- | --- | --- | --- |
| iPhone and iPad | 69, Xcode Cloud workflow "Default" | 9811bbf0, submitted 2026-12-19 08:38 PST | Live: `READY_FOR_SALE`, released 2026-12-22 |
| Mac (native macOS) | 74, Xcode Cloud run 74 of commit `88400f6` (build 70 was submitted as 98264d6b and pulled the same day: the retirement prompt had no Cancel button on the Mac) | 08727ce2, submitted 2026-12-19 10:53 PST | Live: `READY_FOR_SALE`, released 2026-12-22 |

Both versions read `READY_FOR_SALE` from `scripts/asc/release.py status` on 2026-12-22; the iTunes lookup shows `currentVersionReleaseDate` 2026-12-22T09:42:57Z. The What's New text is [release_notes.txt](../fastlane/metadata/en-US/release_notes.txt) for iPhone and iPad and [metadata_mac/release_notes.txt](../fastlane/metadata_mac/release_notes.txt) for the Mac. The details and their tests are in [CHANGELOG.md](../CHANGELOG.md) under 3.3.

## What changed

| Change | Platforms | Where |
| --- | --- | --- |
| Ask Before Switching Models (Settings → Model & Reasoning, off by default): a retiring model stays selected, a send waits with the draft in the box, and the prompt offers Keep Using, Switch and Send, Switch Only and Cancel | iPhone, iPad, Mac | `ChatViewModel+ModelLock.swift`; on the Mac the prompt is a sheet, `ModelSwitchSheet` |
| GPT-6.3 Astra in every model menu; requests to it leave out pro reasoning mode and Ultrafast, which it lacks | iPhone, iPad, Mac | `ModelCatalog.json` revision 3, `CurrentModelCatalog.proByVersion` |
| The retirement prompt shows the shutdown day in UTC (it read a day early west of UTC) | iPhone, iPad, Mac | `ChatViewModel+ModelLock.swift` |
| Pro: estimated cost in dollars under each answer and per conversation | iPhone, iPad, Mac | `ModelPricing`, `TokenUsage.model` |
| Pro: Get Last Answer shortcut | iPhone, iPad, Mac | `GetLastAnswerIntent` |
| Pro can be bought from the App Store page (promoted In-App Purchase), is mentioned once in the chat, and a locked Pro feature opens the Pro sheet at next launch | iPhone, iPad, Mac | `ProStore.receive`, `ProTipService`, `ProAccess.requestPaywall` |
| Sent-message and Details chip contrast (5.42:1, from 3.05:1) | Mac only (build 74); iPhone and iPad in 3.4 | `89bf5e7` |
| Listing: 23 new iPhone and iPad screenshots, 5 new Mac screenshots, new description, keywords and promotional text | App Store | `scripts/screenshots/`, `scripts/asc/screenshots.py` |

No new permissions. OpenResponses Pro stays one purchase at USD 4.99; nothing that was free moved behind it.

## Verification

| Check | Result |
| --- | --- |
| GitHub CI run 50524863060 on `88400f6` | Build & Test, Docs Check, Lint and Security Scan passed |
| Xcode Cloud | iOS build 69 and Mac build 74 `VALID`; Mac run 74 succeeded |
| On the Mac | The Debug build showed the prompt with four buttons including Cancel (2026-12-19) |
| On a device | A Debug build of main was installed on an iPhone 16 Pro Max on 2026-12-19; no result of the checks is recorded |
| Live request to `gpt-6.3-astra` | Not made: no API key on the build Mac |
