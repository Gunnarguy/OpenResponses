# Plan: themed App Store screenshots for OpenResponses 3.3

Written 2026-12-09.  Done on 2026-12-19 for iPhone and iPad: 23 composed screenshots are on the 3.3 listing (iPhone 6.9 inch 8, iPhone 6.5 inch 8, iPad 12.9 inch 7), made with `scripts/screenshots/` and uploaded with `scripts/asc/screenshots.py`.  The Mac set followed the same day: 5 composed screenshots (2880x1800) from `mac_capture.sh`.  Not done: the headlines are still this plan's drafts for Gunnar to reword.  Copies: `~/ASC/openresponses-3.3-assets/`.  The rest of this file is the plan as written.

## Where it stands

| App | Store screenshots (read 2026-12-09) |
|---|---|
| OpenIntelligence 5.8 | 10 iPhone, 8 iPad (App Store listing); Mac set made with its `mac_capture.sh` (6 images per its runbook, 2026-09-23); themed |
| OpenManual 1.7.2 | 7 iPhone, 6 iPad; themed |
| OpenCone 3.2 | 8 iPhone; themed |
| **OpenResponses 3.3** (iOS `6b1ca6e8`, macOS `04a57441`, both PREPARE_FOR_SUBMISSION) | `APP_IPHONE_67` 8, `APP_IPHONE_65` 8, `APP_IPAD_PRO_3GEN_129` 6, `APP_DESKTOP` 4; plain captures, no headline or frame.  Three preview videos on `APP_IPHONE_65` (chart, browser, thinker) |

The theme is OpenIntelligence's `scripts/compose_store_screenshots.py`: a blue panel with soft glows, a bold white
SF Pro Display headline and a regular subline, the screen inside a drawn device (bezel, side buttons, Dynamic Island)
that bleeds off the bottom, and one element lifted out as an enlarged callout so it reads at thumbnail size.  OpenManual
and OpenCone use the same layout.  Gunnar called the first, flat version "a meme" (2026-09-23); the device and callout
version is the one to copy.

3.3 must not be submitted until this is done, or the plain captures stay up until 3.4: a version's screenshots lock
once it is submitted.  Builds 63 (iOS) and 62 (Mac) are VALID and wait.

## Steps

### 1. A screenshot mode in the app (DEBUG only)

OpenResponses has no screenshot mode; OpenIntelligence's `ContentView.ScreenshotMode` is the model.  Add launch
arguments read only in DEBUG builds:

- `--screenshot` turns the mode on: onboarding done, the data-sharing notice accepted, no rating sheet, no tips.
  It also sets `proTip.disabled` (the 3.3 Pro line in the chat, `ProTipService.disabledKey`), as the UI tests do with
  `-proTip.disabled YES`, so no capture shows it.
- `--screenshot-scene <id>` opens the app on one staged scene (list below), drawn by the real views from canned data.
- Status bar: `xcrun simctl status_bar <udid> override --time 9:41 --batteryState charged --batteryLevel 100`.

Canned data is the same kind OpenIntelligence used (a staged answer with real-looking citations).  Every element on
screen must be one the app really draws, and every number must be one it could really show.

### 2. Scenes (draft; Gunnar picks and words them)

| # | Scene | What it shows | Callout | iPhone | iPad | Mac |
|---|---|---|---|---|---|---|
| 1 | Model lock alert | The 3.3 alert: retiring model, replacement, other changes, Keep Using | The alert | yes | yes | yes |
| 2 | Web search answer | An answer with source links and the Web Search steps | The sources | yes | yes | yes |
| 3 | Request Inspector | The exact JSON request and the token counts | The token badges | yes | yes | yes |
| 4 | Python chart | Local Python's chart under an answer | The chart | yes | yes | no |
| 5 | Model picker | GPT-6.2 Sol and Astra, GPT-6 Luna, reasoning effort | The model list | yes | yes | yes |
| 6 | Connectors | Connected accounts and MCP servers | The account rows | yes | no | no |
| 7 | Decisions | Probability bars for a yes-or-no and a score question | The bars | yes | yes | no |
| 8 | API Workbench | A raw request and its streamed events | The event list | yes | yes | yes |

Draft headlines, to replace with Gunnar's words before anything is composed:

| # | Headline | Subline |
|---|---|---|
| 1 | Nothing switches without you | When OpenAI retires a model, you choose what happens |
| 2 | Search the web from any model | Every answer shows the pages it read |
| 3 | See the exact request | Every field, every token |
| 4 | It writes Python. You run it. | On your device, after you tap Run |
| 5 | Every OpenAI model, your settings | GPT-6.2 Sol and Astra, GPT-6 Luna, reasoning your way |
| 6 | Connect your accounts | Notion, GitHub and more through MCP |
| 7 | Ask yes or no, get odds | OpenAI's Decisions API, answered as probabilities |
| 8 | A full API workbench | Requests, streams and exports |

### 3. Capture

- iPhone: a fresh "OpenResponses shots" simulator, iPhone 18 Pro Max, iOS 27.0, native 1320x2868 for
  `APP_IPHONE_67`; `sips -z 2778 1284` for `APP_IPHONE_65`.
- iPad: iPad Pro 13-inch (M4), captures 2064x2752; resize to 2048x2732 for `APP_IPAD_PRO_3GEN_129`.
- `xcrun simctl io <udid> screenshot` needs no permission.  Never the "OpenResponses demo" simulator.
- Mac (`APP_DESKTOP`, 2880x1800): port OpenIntelligence's `scripts/screenshots/mac_capture.sh` (with `winid.swift`).
  It runs from the Claude app's Terminal panel, because screen recording belongs to Claude.app and the agent's Bash
  cannot use `screencapture`.  macOS asks once to let it place the window.  Sheets are separate windows and are
  missed, so the Mac alert scene may need the alert shown in the main window or left out.

### 4. Compose

Copy `compose_store_screenshots.py` to `scripts/screenshots/compose_store_screenshots.py` here, keeping the panel,
fonts (`/Library/Fonts/SF-Pro-Display-Bold.otf` and `-Regular.otf`, present on this Mac), device drawing and glow
unchanged.  Only `SCENES`, the callout boxes and the icon path change.  One contact sheet of every image goes to Gunnar.

### 5. Gunnar reviews

He sees every composed image before upload.  Headlines are his words; nothing is uploaded on a draft headline.

### 6. Upload and submit

- Port OpenIntelligence's `scripts/asc_upload_screenshots.rb`: it uploads every new image before deleting any old
  one, keeps to 10 per set, and sends `mac-*` files to `APP_DESKTOP` on the macOS record.  Per image: POST
  `appScreenshots`, PUT the byte ranges, PATCH `uploaded: true` with the MD5, wait for `COMPLETE`.
- Replace the four sets on both 3.3 versions.  Keep the three preview videos unless Gunnar wants them redone.
- Then attach builds 63 and 62 and submit (`release.py attach --go` and `submit --go`, each with and without
  `--mac`), at his word.

## Needs from Gunnar

1. "Go".
2. The scene list and the headline words.
3. Whether staged canned content is fine for every scene, or the web search and Python scenes should come from a live
   request (that needs his API key typed into a simulator by him).
4. Once, during the Mac capture: macOS's prompt to let the Terminal panel control System Events.

## Costs and risks

| Item | Estimate |
|---|---|
| Screenshot mode and staged scenes | 2 to 3 hours of agent work, with unit and UI tests |
| Captures (iPhone, iPad) | 30 minutes |
| Mac capture | 30 minutes, plus his one approval |
| Compose and contact sheet | 1 hour |
| Upload and read back | 20 minutes |
| Disk | Two new simulators and one build: about 6 to 8 GB.  12 GiB was free on 2026-12-09 (LOW); check `~/.agents/bin/disk_brief.sh` first and delete the simulators after |

The screenshot mode is app code, so it ships in the next build; it is DEBUG-only and does nothing in the App Store
build.  Adding it after builds 63 and 62 does not require a new build, because the screenshots are captured from a
local Debug build.
