# Changelog

This changelog records implemented application behavior. Version 2.6 includes committed development after the last 2.5 source state and the September working-tree additions. Release dates below are documentation/verification dates, not inferred App Store publication dates.

## 3.4 — in development

**Marketing version:** 3.4 in all four `MARKETING_VERSION` lines, moved on 2026-12-22 after 3.3 went live on both platforms. Planned (Gunnar, 2026-12-19): Pro spend tracking over time with a budget warning, and Pro compare models side by side. Not started.

### On main for iPhone and iPad; already in Mac build 74

- **Sent messages and the Details chip are easier to read.** Your own message bubble is a solid blue (`#0066D6`) with white text at 5.42:1; it was the accent colour at 80% (about `#3395FF`), 3.05:1, under the 4.5:1 minimum. The bubble's copy, share and more icons are white. The Details chip under the chat uses `Color.accessibleTint` (`#005FCC` light, `#66B2FF` dark) on a solid `Color.chipBackground`: 5.4:1 light and 7.6:1 dark, from 3.25:1. The bubble is one accessibility element with a Copy action, and the conversation list's plus button is labelled New Chat. Merged on 2026-12-19 after the 3.3 builds were submitted; Gunnar decided the same day that it ships in the next version. Xcode Cloud run 72: the sent-message audit passed in light and dark mode.

## 3.3 — released December 22, 2026 on iPhone and iPad (build 69) and Mac (build 74)

**Marketing version:** 3.3 in all four `MARKETING_VERSION` lines, moved on 2026-12-09; 3.3 created in App Store Connect for iOS (`6b1ca6e8`) and macOS (`04a57441`) the same day. Submitted 2026-12-19, live 2026-12-22 (both versions `READY_FOR_SALE` in App Store Connect; `currentVersionReleaseDate` 2026-12-22T09:42:57Z in the iTunes lookup). Release notes: [docs/ReleaseNotes_3.3.0.md](docs/ReleaseNotes_3.3.0.md).

- **Mac: the retirement prompt has its Cancel button.** On the Mac the prompt was an alert with four buttons, and macOS drew three of them: Keep Using, Switch and Send and Switch Only, with no Cancel, although the text names it (seen in build 70 on 2026-12-19 while capturing Mac screenshots; iPhone and iPad showed all four). The Mac now shows the same title, message and choices in a sheet (`ModelSwitchSheet`), drawn from one list that always ends in Cancel (`ModelSwitchRequest.choices`); Escape is Cancel. Mac 3.3 was pulled from review for this and resubmitted with a new build.
- **The retirement alert shows the right day.** OpenAI publishes a shutdown day as midnight UTC, and the alert formatted it in the device's time zone, so west of UTC it read a day early (January 13, 2027 for a January 14 shutdown, in Pacific time). The day is now read in UTC.
- **App Store listing.** 23 new screenshots for iPhone and iPad from a DEBUG-only screenshot mode (`--screenshot`, `scripts/screenshots/`, `scripts/asc/screenshots.py`), new What's New, description, promotional text and keywords, and OpenResponses Pro promoted on the product page with a 1024x1024 image (purchase version 2). The Mac listing has 5 screenshots in the same theme (`scripts/screenshots/mac_capture.sh`).
- **GPT-6.3 Astra** (released December 11, 2026) is in every model menu, second after GPT-6.2 Sol, which stays the default. It takes reasoning effort low through max, Fast but not Flex or Ultrafast, async tool calls and multi-agent, and it has no pro reasoning mode ("GPT-6.3 Astra doesn't support Pro mode or Ultrafast mode", OpenAI's GPT-6.3 guide, model page and reasoning guide, read 2026-12-19). Until now the app had no entry for it and assumed pro mode for every release after the ones it lists, so a preset in pro mode sent `reasoning.mode: "pro"` to `gpt-6.3-astra`, which the model does not support. Now the request leaves `mode` out (OpenAI then runs standard mode), the Pro choice is not offered on it, and a release after GPT-6.2 that the list does not name gets pro mode only once the list has it (`CurrentModelCatalog.proByVersion`). A saved Ultrafast or Flex tier is left out as before. The docs-page reader also understands the new page wording for reasoning efforts. `ModelCatalog.json` revision 3. Not added: persistent reasoning, audio input and the video tool, which are new with this model. Tests: `testGPT63AstraRequestLeavesOutProModeAndUltrafast`, `testTheGPT63AstraPageLayoutGivesItsEffortsAndNoProMode`. No live API call was made.
- **Ask Before Switching Models** (Settings > Model & Reasoning, off by default). A preset naming a model OpenAI is retiring moved to the replacement on its own, with nothing on screen, and the next message went there. With the setting on, the model stays selected and the chat bar marks it; a send waits with the draft still in the box, and an alert names the old model, the replacement and every other setting the switch changes (pro reasoning, reasoning effort and summary, the browser tool, service tier), with Switch and Send, Switch Only, and Cancel. An approved switch adds "Switched from X to Y" to the chat. **Keep Using** is offered while OpenAI still serves the old model (it is in the account's last GET /models list and any `shutdown_date` there is ahead; OpenAI's deprecations page: a deprecated model can still be used "until its shutdown date"), and only when the app knows that model's settings, so its request goes out with its tools and reasoning as before rather than stripped. A kept model is not asked about again until OpenAI stops listing it or its shutdown date passes; the chat notes "Kept X until OpenAI shuts it down on DATE". A model on a retired list could be moved up to the six months' notice OpenAI gives before shutdown; keeping covers that time. Stored app-wide in UserDefaults (`askBeforeSwitchingModels`), not in the preset, so saved presets decode unchanged (`ChatViewModel+ModelLock.swift`, `ModelCompatibilityService.getCapabilities`; 14 tests in `ChatViewModelLifecycleTests`). Asked for by a user by email on 2026-12-03.
- **OpenResponses Pro, mentioned once in the chat.** After the third answer that finished cleanly with your own key, one line above the message field says what Pro adds and its price, with See Pro and Close. It shows once on a device and never again, never with Pro unlocked, in Explore Demo, or on the answer that asks for a rating (`ProTipService`, `ChatView.proTipLine`). Until now Pro showed only in Settings and on locked features. At Gunnar's word, 2026-12-18.
- **Pro can be bought from the App Store page.** A purchase started on the product page (a promoted In-App Purchase) is completed in the app (`PurchaseIntent.intents`, iOS 16.4 and macOS 14.4 and later); one started during onboarding waits until onboarding ends, and an account that already has Pro is not charged again and is told so (`ProStore.receive`; Apple's "Supporting promoted Apple In-App Purchases in your app", read 2026-12-18). Turning the promotion on in App Store Connect is a separate step. Tests: `ProTipServiceTests` and the App Store purchase tests at the end of `OpenAIServiceTests.swift`. Detail: [docs/pro-purchase.md](docs/pro-purchase.md).
- **Pro: conversation cost in dollars (new, Pro only).** Under each answer's token counts, "Estimated cost" shows what the answer cost, and Export & Import > Conversation Metadata shows the conversation's total. Computed on the device from the answer's token counts (input, cached input, cache writes by lifetime, output) and a price table built into the app from OpenAI's pricing page, Standard rates, read 2026-12-19 (`ModelPricing`, 24 models: every model in `ModelCatalog.json`, GPT-6.3 Astra included). A request over 272,000 input tokens uses the Long rates. It is an estimate: Fast, Flex and Batch rates, regional surcharges, tool call fees and image generation are not included. An answer now saves the model that produced it and its 12-hour cache writes with its token counts (`TokenUsage.model`, `cacheWrite12h`, both optional, so saved conversations decode unchanged); answers saved before 3.3 have no model and show no cost. Without Pro the row reads "Estimated cost · Pro" and opens the Pro sheet. Token counts stay free, as before.
- **Pro: one more Shortcuts action (new, Pro only).** "Get Last Answer" returns the last answer of the most recent conversation from this device, with no request to OpenAI. It is in the Shortcuts app and has Siri phrases (`GetLastAnswerIntent`; three App Shortcuts of Apple's ten), and it asks for the device to be unlocked first (`authenticationPolicy: .requiresAuthentication`), because the answer comes from saved chats. Not yet run on a device.
- **A locked Pro feature now leads to the Pro sheet.** The share sheet's locked screen and a locked Ask OpenResponses used to say "go to Settings > OpenResponses Pro" and stop there. Both now leave a note for the app (`ProAccess.requestPaywall`), so the Pro sheet is the first thing shown when OpenResponses is next opened, and the message says so: "… is part of OpenResponses Pro, a one-time purchase. Open OpenResponses and the Pro page will be waiting." New Chat already worked this way.
- **Pro sheet and Settings copy.** The sheet says what each feature does in one or two plain sentences (the share sheet's limit of 10 images or files, the cache's 12 hours instead of 30 minutes), lists Conversation cost as a fourth feature, says under the button that the purchase is paid once to Apple and that Restore Purchases brings it back on other devices, and on the Mac leaves out the share sheet, which the Mac app does not have. The Settings row shows the price from the App Store ("$4.99 once") in place of "Shortcuts, Share", and Settings search finds OpenResponses Pro, Siri, Shortcuts, Share Sheet and Conversation Cost. The one line in the chat now reads "Ask from Siri or the Action button, or share into a chat from any app. That's OpenResponses Pro, $4.99 once." Nothing that was free moved behind Pro, and the price is unchanged. Tests: `ProAccessTests`, `ProTipServiceTests`, `ProExtrasTests`.

## 3.2 — released December 2, 2026 on iPhone and iPad (build 59) and Mac (build 61)

**Marketing version:** 3.2 in all four `MARKETING_VERSION` lines, moved on 2026-11-23 after macOS 3.1 went live. Submitted 2026-12-01, live 2026-12-02 (`currentVersionReleaseDate` 2026-12-02T16:23:51Z on both iTunes lookups). Release notes: [docs/ReleaseNotes_3.2.0.md](docs/ReleaseNotes_3.2.0.md).

- **iPhone and iPad: the shared code of the native Mac app.** iOS build 57 was archived from `3c59e7f`, before the native macOS work (`6c062a6`, 2026-11-22), so 3.2 is the first iOS build with it: about 60 app files changed between `3c59e7f` and 3.2, most of them platform conditionals. On the Mac, 3.2 differs from build 60 only by the two fixes below. Device check before submitting: chat, attachments, Settings and voice on an iPhone.
- **Mac: no Take Photo.** The Mac's attachment menu listed Take Photo, which only opened "Camera not available" because the Mac has no photo-taking picker. It is now left out on the Mac (`ChatInputView.accessoryButtons`). Found 2026-11-23 by the documentation audit; macOS 3.1 build 60, on the App Store, still has the item.
- **Web page previews can be turned off** ([issue #78](https://github.com/Gunnarguy/OpenResponses/issues/78)). An answer that links to a web page shows that page, loaded, under the answer (`WebContentView`, 300 points tall per link). Turning off every Response Includes switch didn't hide them, because those switches only choose what the API returns (`include[]`). New switch: Settings → Tools → Search → Web page previews (`WebPagePreviews`, stored as `showWebPagePreviews`, on by default so nothing changes for anyone who leaves it). Off, the links stay in the answer's text and the pages aren't loaded. The Response Includes footer now points to the switch. Tests: `WebPagePreviewsTests`, 4.

## 3.1 — released November 23, 2026 on iPhone and iPad (build 57) and Mac (build 60)

**Marketing version:** 3.1 in the app and the share extension (four `MARKETING_VERSION` lines), moved on 2026-11-22 after 3.0 went live on November 20. Submitted for review November 22, 2026 as build 57 (Xcode Cloud run 57 of commit `3c59e7f`), together with the OpenResponses Pro In-App Purchase, in review submission 639883b0, and approved: App Store Connect read `READY_FOR_SALE` for iOS 3.1 and `APPROVED` for the Pro purchase on November 23, 2026. macOS 3.1, the first Mac version, was submitted the same day as native build 59 (archived on this Mac, signed with Xcode's account, uploaded with xcodebuild -exportArchive) in review submission 199c4543; that evening build 60, with the `NSColor.systemGray` fix (`9f751f9`), replaced it in submission e526d156, approved and `READY_FOR_SALE` on November 23 (App Store Connect, read 2026-11-24 02:02 UTC). A Mac Catalyst build 58 uploaded earlier that day was never attached. Pushed to `main` on 2026-11-20 with `[ci skip]` on the head commit, so no Xcode Cloud archive ran while 3.0 was in review; a push without it archives this code. Detail: [docs/share-shortcuts-mac.md](docs/share-shortcuts-mac.md).

- **OpenResponses Pro.** A one-time In-App Purchase (USD 4.99, non-consumable, product `Gunndamental.OpenResponses.pro`) unlocks the three 3.1 features that work outside the chat: Shortcuts and Siri, the share sheet entry, and the 12-hour prompt cache lifetime. Everything in 2.9 and 3.0 stays free, and so do the new models, the fixes and the Mac app; the app stays bring-your-own-key. One purchase covers iPhone, iPad and Mac. Settings has an OpenResponses Pro row with Buy and Restore Purchases. A locked feature says so and opens the Pro sheet: Ask OpenResponses answers with how to unlock it, New Chat opens the app on the Pro sheet, the share sheet shows a Pro message with Close, and Request Options lists "12 hours (Pro)" with a lock. The app records the purchase in the App Group so the share extension can read it, and StoreKit's current entitlements decide it (refunded or revoked purchases lock again). Detail: [docs/pro-purchase.md](docs/pro-purchase.md).
- **Source previews load.** A web search source whose page has an embedded frame (an `about:srcdoc` or `data:` iframe, which most news pages have) showed "Navigation blocked: URL scheme 'about' is not allowed" in place of the page. Frames on other schemes are still blocked, but quietly; the error shows only when the page itself is on a blocked scheme. Seen on the iPad while taking App Store screenshots, 2026-11-22.
- **One Notion, not two.** When a Notion account is signed in under Connectors and an integration token from an earlier version is still saved, the token row says both send Notion tools and offers Remove Token, which deletes only the token from this device's Keychain. A service with an account no longer shows again in the Popular and registry lists below Connected; a second account (another Notion workspace, say) is added from the account's own page with Connect Another Account.
- **Shortcuts and Siri.** "Ask OpenResponses" sends a question with a saved preset (or the current settings) and an optional image, PDF or text file, and returns the answer as text without opening the app. It asks for the same Allow & Send consent as the chat and turns off the tools the app runs itself (browser, local Python, function and custom tools, Calendar, Reminders, Contacts, direct Notion tools, multi-agent). "New Chat in OpenResponses" opens a new chat with text in the message field and files attached, unsent. Both work from iOS 17, from Siri, Spotlight, the Action button and the Shortcuts app.
- **Share sheet.** OpenResponses appears in the share sheet for text, a web link, up to 10 images and up to 10 files. Add a question, tap Save, and the next time the app comes forward it opens a new chat with all of it in place. Nothing is sent from the sheet. The extension and the app share an App Group (`group.Gunndamental.OpenResponses`).
- **Mac.** OpenResponses is a native macOS app (2026-11-22, at Gunnar's word: "macosify it like how we did with OpenIntelligence"), built from the same sources on the same bundle ID (universal purchase), not Mac Catalyst. The window is a sidebar of conversations (search by meaning or words, Delete in each row's context menu and on the Delete key) beside the chat, with New Chat, Share, Compact and Settings in the toolbar. Settings… (⌘,) opens its own window laid out like System Settings: pages in a sidebar with search, the page on the right, Pro, Demo Mode and Reset at the foot. Attaching uses the Open panel, exporting the Save panel, sharing the system Share menu; sheets get Mac sizes and grouped forms; the chat's buttons and menus are borderless Mac controls. iPhone-only pieces stay off the Mac: the camera, Text Size (Mac apps follow the system's text size), haptics, the share extension. On the Mac, Pro's state and the shortcut inbox live in the app's own container (no App Group), the API key is in the data protection keychain, and the computer-use browser renders in an off-screen window made only when it runs. The Mac archive builds for Apple silicon and Intel; Swift has no `Float16` on Intel, so conversation search stores its vectors through Accelerate there, byte for byte the same as `Float16` elsewhere (checked on 12 values, arm64 against x86_64 under Rosetta). Fixed on the way: every sheet presented from the chat and Settings passes ChatViewModel explicitly (a sheet without it stopped the Mac app: "No ObservableObject of type ChatViewModel found"), and six messages that still pointed at "Settings → General" now name the row that holds the setting.
- **GPT-6.2 and GPT-6.1 Terra.** GPT-6.2 Sol (released November 17) is the default for new presets, and GPT-6.2 Astra and GPT-6.1 Terra (October 26) are in every model menu. GPT-6.2 rejects reasoning effort `none`, so it offers low through max; Terra offers none through max. Existing presets keep their model.
- **Instructions on GPT-6.2.** GPT-6.2 puts top-level `instructions` after the input and bills them uncached on every turn, so OpenResponses sends the system prompt and tool guidance as a developer message, the first input item, which the API can cache. A chained turn doesn't send it again, because the history already holds it. If the system prompt changes mid-chat, the new one goes as top-level instructions marked as replacing the earlier one. Earlier models are unchanged.
- **Service tiers per model.** Request Options offers only the tiers the model has: no Flex on GPT-6.2, and Ultrafast only on GPT-6.2 Astra and Sol, GPT-6 Astra and GPT-6.1 Sol. A saved tier the model lacks is left out of the request (OpenAI then uses Auto) instead of failing with HTTP 400, and the screen says so. The footer gives the Ultrafast price on GPT-6.2: 3 times Standard through February 28, 2027, and 6 times from March 1.
- **Prompt cache lifetime.** Request Options has a 30-minute or 12-hour cache lifetime (`prompt_cache_options.ttl`) for GPT-5.6 and later. Writing a 12-hour cache costs 2.5 times the input rate, against 1.25 times.
- **Blocked domains.** Web search's blocked domains are now the API's `filters.blocked_domains` instead of a sentence in the instructions. Both domain lists take up to 100 entries, and a pasted URL is cut to its domain.
- **Retired models.** Presets move to the replacements on OpenAI's deprecations page: gpt-5 and o3 to GPT-6.1 Sol, gpt-5-mini to GPT-6.1 Terra, gpt-5-nano to GPT-6 Luna, and gpt-5-pro and o3-pro to GPT-6.1 Sol in pro mode. GPT-4o, GPT-4o mini, GPT-4.1 and GPT-4.1 mini will move to GPT-6 Luna, GPT-5.1 to GPT-6 Sol, and GPT-5.4 nano to GPT-6 Luna, once the account's model list gives their shutdown date.
- **Misalignment stops.** When OpenAI's misalignment monitoring stops a request (HTTP 403 or a stream error with `misalignment_policy_violation`), the chat says so and doesn't retry it or run further tool rounds, as OpenAI's guide asks.
- **Wording.** The welcome card, the consent sheet and the demo text say "this device's Keychain" instead of "the iOS Keychain".
- **For agents.** `scripts/ship_device.sh` builds, installs and launches on a paired iPhone or iPad. CLAUDE.md gains Verify and Ship sections. The `platform-audit` skill reruns the OpenAI and Apple documentation audit; the first one is `docs/research/openai-api-gaps-2026-11.md` and `docs/research/apple-platform-2026-11.md`.

### Verification

- 2026-11-20, OpenAI API gaps: unit tests 401, 398 passed, 3 skipped, 0 failed, including the 10 new `OpenAIAPIGapTests`; `bash scripts/ui_tests.sh` 7 tests, 0 failures. That run also fixed the share inbox order: two items saved in the same second could come back swapped, because their dates had no fractional seconds. Not tried against the live API.
- 2026-11-20, `xcodebuild test ... -destination 'id=54DDDEDE-3B99-48F6-9A30-C65B825A6440' -only-testing:OpenResponsesTests`: 392 tests, 388 passed, 4 skipped, 0 failed (result bundle summary), including the 8 new `SharedInboxAndShortcutTests`.
- 2026-11-20, `bash scripts/ui_tests.sh`: 7 UI tests, 0 failures (** TEST SUCCEEDED **), after the tests started locking portrait: a simulator left in landscape had failed the chat audit on contrast.
- The simulator build embeds `OpenResponsesShare.appex`; `Metadata.appintents` lists `AskOpenResponsesIntent`, `NewChatIntent` and 2 App Shortcuts.
- Mac Catalyst: compiled unsigned and launched on this Mac (onboarding and the chat screen drew). The menu commands were not seen working.
- Not done: a device build. The App Group must be registered first; on 2026-11-20 Xcode was signed out ("No Accounts") and xcodebuild rejected the App Store Connect API key for provisioning ("Authentication failed").

## 3.0 — released November 20, 2026 (build 56)

**Marketing version:** 3.0. Submitted for review November 19, 2026 as build 56, the Xcode Cloud run 56 archive of commit `2b70581`, which replaced build 55 (commit 7a12b34) on the 3.0 version: build 55 had the Decisions, rating, tool-step and Calendar work below but none of the Settings, Text Size, Connectors and large-text work, which was first written up as 3.1 and was folded into 3.0 at Gunnar's word the same day ("ensure ASC metadata is now reflecting EVERYTHING"). App Store text: [release_notes.txt](fastlane/metadata/en-US/release_notes.txt).

### Added

- Decisions (Settings, under Developer; it was on the Advanced tab under Developer Operations before the Settings redesign below): a screen for OpenAI's Decisions API (`POST /v1/decisions`, generally available; guide and API reference read November 13, 2026). Write some input, optionally add a photo, and ask up to 400 questions of three types: yes or no (the probability the statement is true), choice (one of 2 to 255 values, with a probability for each) and score (2 to 10 ordered levels; the answer is a probability-weighted average of the level numbers, so it can fall between levels). Answers show as bars with each answer's confidence, a refusal says the model declined that question, and an answer type the app doesn't know yet is shown by name. The footer gives the input tokens and the cost at $0.10 per million input tokens (answers are not charged). It uses `gpt-6-luna`, the only model Decisions accepts. Three examples (a support ticket, a bug's severity, a product photo) are in the ⋯ menu, which also copies the request JSON. Questions are kept on the device; the input and photo are not. A photo is sent as a JPEG of at most 1,536 pixels on its longest side. The screen asks for the same data-sharing consent as the API Workbench and stays offline in Demo Mode.
- The API Workbench has a "Create decision" endpoint with the support-ticket example.
- `scripts/decisions_probe.sh [Keychain service]` sends the support-ticket example to the live API with a key read from the Keychain, which it passes to curl on stdin.
- Tests: 9 in `DecisionsTests` (request shape, image input, names, every validation message, every answer type including a refusal, a boolean choice and an unknown type, the cost estimate, saved questions, image resizing, the Workbench endpoint, and the answer cards drawn with `ImageRenderer`); the full unit suite ran 370 tests, 3 skipped, 0 failures. The answer cards first cut the score line short; the confidence now has its own line.
- The app asks for an App Store rating with Apple's own sheet (SwiftUI `requestReview`; `RequestReviewAction` and the Human Interface Guidelines' Ratings and reviews page read November 14, 2026, and the declaration confirmed in the iOS 27.0 SDK). Until now it never asked: on November 14, 2026 it had 359 first-time downloads and 1 US rating. It asks two seconds after a chat answer finishes, on the first answer that finished with no failed or cancelled tool step, or on the third finished answer of any kind, once per app version and never within 14 days of the last ask. It never asks at launch, during onboarding, in Explore Demo, from a button or under tests, and an error, a stopped answer or one waiting for an approval doesn't count. If the app is not in front, or the next answer has started, the request is held and made on the next return to the app, and the ask is recorded only when the request was made. Apple decides whether the sheet shows (at most three times in 365 days, never in TestFlight). About has a "Rate OpenResponses" link that opens the App Store's review form. 14 tests in `ReviewPromptServiceTests`.

### Fixed

- A function call's step shows its arguments while the model writes them. The app ignored `response.function_call_arguments.delta` and `.done`, so the step stayed empty until `response.output_item.done` finished the item (Responses API streaming events reference, read October 19, 2026). Calls still run from that item, as before. The app now also recognizes `response.custom_tool_call_input.delta` and `.done`, but a custom tool call has no step yet, so nothing shows for it.

- Calendar and Reminders accept a date or time with no time-zone offset. The tool schemas ask for the device's offset ("preferably"), and models leave it out: on October 21, 2026, GPT-6.1 Sol sent `"2026-11-04T18:30:00"` for each game on a photographed schedule, and 2.9 rejected all twelve `createAppleCalendarEvent` and `createAppleReminder` calls with "The provided date is not a valid ISO 8601 timestamp", although ISO 8601 allows a local time. `AppleDateUtilities.parseToolDate` reads a value with no offset in the device's time zone, with or without seconds or fractional seconds and with a space for the T; a value with an offset or `Z` means that moment, now also without seconds ("2026-11-04T18:30-08:00"). Every field is checked (ASCII digits, a real day of the month, hours to 23), so anything else is still refused. A local time that a daylight-saving change skips moves forward by the gap, and a bare date is the start of that day even where midnight is skipped. The tools go through three helpers: `eventInterval` refuses a bare event date with a message asking for times (the app makes timed events only), `reminderDue` gives a bare due date a due day with no time, and `queryRange` makes a bare end date in a Calendar or Reminders query cover the whole day. `parseISO8601` stays strict, because the file converter uses it to recognize date columns. In a query, a UTC midnight or 23:59:59 means the local day's boundary with or without seconds. Tests: 15 new in `AppleDateUtilitiesTests`, which call the helpers the tools use, and one saves a reminder with a due day through `AppleProvider` and reads it back from EventKit with no hour (it skips where the test host has no Reminders access, as on CI); the two older assertions that `parseQueryDate` refuses a local time and a bare date were replaced by other refused inputs, and those two values are now expected to parse.

### Changed

- Settings is one list of named pages instead of five segmented tabs (General, Model, Tools, MCP, Advanced), at Gunnar's request on November 19, 2026 ("holy shit are some of the best options hidden"). Before, Local Python, the hosted shell, multi-agent, tool search, async and programmatic tool calls, moderation, the image options, the voice settings and the API Workbench all sat at the bottom of the Model tab under one "Current Responses capabilities" heading, below the model card, and Verbosity was there twice. Now:
  - The root lists API Key, Model & Reasoning, Instructions, Response Format, Voice, Tools, Agents & Tool Calling, Connectors, Files & Vector Stores, Prompt Library, API Workbench, Decisions, Batch Jobs, Request Options, Privacy & Safety, Text Size and About. Each row shows what is set now (for example "gpt-6-sol · Medium", "4 on", "Saved").
  - A search field finds about 50 options by name or by a word in their description ("pyodide" finds Local Python) and opens the page that holds each one.
  - Tools groups every tool by what it does (Search, Your documents, Run code, Create, Act for you, Other apps), each with an icon and one line saying what it does. Local Python and the hosted shell are next to Code Interpreter; Code Interpreter's memory, File Search's hybrid ranking and Web Search's live access sit under the tool they change; the Custom Tool has its own page.
  - Agents & Tool Calling holds tool choice, parallel calls, the call limit, multi-agent, tool search, async and programmatic calls, tool rounds and Background Mode. Privacy & Safety holds Store on OpenAI, moderation, data-sharing consent and the safety identifier and prompt cache key. Truncation and streaming moved to Response Format.
  - Options are named for what they do ("Use tools: When useful / Always / Never", "Answer length: Short / Medium / Long", "When the chat gets too long: Stop with an error / Drop the oldest messages"); the values sent to the API are unchanged, so saved presets load as before.
- UI tests: the voice-sheet regression test opens Voice from the Settings root, and a new test searches "pyodide" and lands on Tools.
- Settings rows at the accessibility text sizes put the value under the title and drop the icon tile. Side by side, the largest size broke words into pieces ("Op / en / AI / API / Ke / y", "No / t set"); seen on simulator 54DDDEDE at Accessibility XXXL on November 19, 2026, and fixed the same day. Toggle rows drop the icon tile at those sizes too.
- Connectors (formerly Connected Apps), at Gunnar's request on November 19, 2026 ("I want people to be able to connect literally whatever they possibly are able to connect"):
  - The page opens on the popular services grouped by kind, with nothing to type, and below them every remote server in the public MCP Registry, loaded 100 at a time as the list scrolls. The search field filters both, searching the registry after a pause in typing; the "Search the MCP Registry" button and the category picker are gone. Adding a server by its address is the last row.
  - Services marked "Provider setup required" had no button. They now say "Sign-in or key" and offer Try Signing In, plus Connect with a key or token for a personal key from that service's settings.
  - GitHub's official server is in the popular list. OpenAI's own connectors with no server address (Gmail, Google Drive and the rest) are no longer listed, since the app can't sign in to them yet.
  - Notion is one more connector: the Tools page's "Existing Notion integration" section is gone, and a Notion integration token saved by an earlier version shows on the Connectors page as "Notion (integration token)", with its own Use in this chat switch.
  - The root row and its Tools-page link show how many connections this chat uses ("1 of 2 on", or "None yet").

- At the accessibility text sizes (Gunnar, November 19, 2026: "fix those"):
  - A tool step in the chat puts its status under the name and leaves out the tool icon. Before, at Accessibility XXXL it read "fet / c…" and "Fai / led" with the icon spilling out of its 16-point box.
  - Onboarding pages scroll when their text is taller than the page, and the AI notice and terms under them scroll in their own area. Before, they were cut to "Welcome…", "Experience t…" and "AI-generated content can be inc…".
  - The chat's floating Details button has a capsule background, so it no longer sits directly on message text.
  - The message field gets its own line with its buttons under it. Before, it shared one line with four buttons and showed "Mes…".
  - Both chat-screen audits now pass, including `testLargestTextSizeKeepsTheChatScreenReadable`.

### Added (Text Size)

- Text Size (Settings → Text Size), at Gunnar's request on November 19, 2026: "Same as iPhone" by default, or any of the twelve system sizes on a slider, for OpenResponses only. It is applied as a trait on the app's windows, so sheets such as Settings follow it; a SwiftUI `.dynamicTypeSize` on the root view did not reach them (seen the same day). Checked on simulator 54DDDEDE with the phone at Accessibility XXXL and the app at Default: the chat and Settings both drew at the default size.

### Verification (November 19, 2026, simulator 54DDDEDE, iOS 27.0)

- Unit suite: 384 tests, 3 skipped, 0 failures. UI tests `testSettingsPassTheAccessibilityAudit`, `testSettingsSearchOpensThePageThatHoldsAnOption` and `testVoiceSettingsStayOpenFromSettings` pass.
- The Settings audit passes with the "Assistant" and "What the assistant can do" headers added to the test's known audit quirks. The audit reports them as "Dynamic Type font sizes are partially unsupported" against the frame of the system's full-width header container, whatever the header holds (a String, a Label, an icon and text, an explicit font), while a screenshot at Accessibility Large showed both headers grown, the second wrapping to two lines.
- Account sign-in and key connection to a live service were not tried.

## 2.9 — released October 2, 2026 (build 54)

**Marketing version:** 2.9. Released October 2, 2026 as build 54, the Xcode Cloud run 54 archive of commit `baff2fc`, after one submission on October 1. App Store text: [release_notes.txt](fastlane/metadata/en-US/release_notes.txt) and [2.9 release notes](docs/ReleaseNotes_2.9.0.md). Everything below was found while filming the app's demo videos on 2.8.

### Fixed

- Tool steps no longer stay on "Queued" after they finish. A step moved on only at `response.output_item.completed`, an event the Responses API doesn't send: it ends every output item with `response.output_item.done` (openai-python's stream event types, read October 1, 2026). Web search, file search, Code Interpreter, image generation and MCP steps now show Running while they work and Completed or Failed when they end. The app's own functions, the browser steps of Computer Use among them, show Running until the app has run them, then Completed, or Failed when their output starts with "Error" (the browser's failures read "Error processing …").
- A failed MCP tool shows Failed. Its error carries `content` instead of `message` (openai-python's McpToolCallError), the app couldn't read the item, and it dropped the event.
- The answer after a tool call starts a new paragraph. Text from a new output item ran straight on from the text before it ("retrying.The Chicago Cubs") on the streaming path taken with Computer Use and with models older than GPT-5.6 or specialized ones such as Codex models; the path the other GPT-5.6 and GPT-6 models take already separated them.
- The note the app shows when a tool fails goes away once the model starts its answer, as intended. Each round of a tool loop forgot the notes when its response completed, so after a round that only called another tool, or a second failure, the note stayed above the answer.
- A Code Interpreter chart shows once. The app keeps each generated picture with the message's images too, which is the copy a saved conversation keeps, and the message drew both. The same file could also be added again from a link in the answer, and code that displayed a chart and also saved it got it cited twice: Code Interpreter keeps the displayed plot as a file named by its own id (one chart was listed three times). Each file is listed once now, and a plot that matches a file the code saved shows once, as the saved file. A reopened conversation no longer lists the chart again as "Content not loaded", and generated text files keep their words: every saved file came back as "Content not loaded", though a text file's words were saved. A picture that failed to load stays listed with its error.
- Reasoning summaries show their formatting. A summary's heading showed its Markdown asterisks ("**Calculating tip distribution**").
- GitHub CI's unit tests no longer fail on a slow shared runner: the chat lifecycle tests wait up to 15 seconds instead of 1 for background work, and the WebKit browser tests retry a first page load that times out. Run 36751566276 on September 30 failed six timing tests this way while the same code passed locally and on the previous run.
- The warning shown when you turn on Computer Use said it "can control apps". It drives only the app's own off-screen browser, and the warning says so now.

### Changed

- Tool steps are named as Settings names the tools ("Code Interpreter", "Web Search", "File Search", "Image Generation") instead of by the API's item types ("code_interpreter_call", or "Image Generation Call" with GPT-5.6 and GPT-6 models), and a Code Interpreter step opens to the Python it ran.

## 2.8 — released September 30, 2026 (build 51)

**Marketing version:** 2.8. Xcode Cloud assigns the build number; build 49 (September 28) is the first 2.8 archive, and the build submitted for review is the Xcode Cloud archive of the commit that prepared this entry. App Store text: [release_notes.txt](fastlane/metadata/en-US/release_notes.txt) and [2.8 release notes](docs/ReleaseNotes_2.8.0.md). GPT-Live behavior was checked against OpenAI's Live reference and guides on September 28, 2026, and model settings against OpenAI's model pages, GPT-6 guide, reasoning guide and async tool calling guide on September 29, 2026.

### Added

- GPT-6.1 Sol (`gpt-6.1-sol`, released September 29, 2026) is in every model menu with its documented settings: reasoning effort low to max (it rejects `none`, so a saved `none` is sent as `low`), pro reasoning mode and async tool calls.
- New models show up with the right settings without an app update. The model menus list every current GPT model the account's model list includes (GET /models, once per launch), and for a model the app does not know yet it reads that model's page on OpenAI's docs site once for its reasoning options and summary, then again weekly. A model whose entry in the account's model list shuts down within 30 days leaves the menus, and a preset using it moves to its replacement. The known models, their settings, the default model and retirements now live in one built-in file. Details: docs/model-catalog.md.
- Local Python: with Settings → Local Python on, the assistant can write Python and, after you approve each run in a sheet that shows the code, run it on your device. It runs Pyodide 314.0.7 (CPython compiled to WebAssembly, bundled, MPL-2.0) in a sealed web view: standard library only, no network, no files, no package installs, a fresh namespace each run, and a 30-second limit. The runtime adds about 13.5 MB before compression.
- Search your conversations: the Conversations list has a search field that matches by meaning with Apple's on-device language model and falls back to matching words where your language has no model. Nothing leaves the device; vectors are cached per message and refreshed when a message changes.
- Sign-in for MCP providers that refuse the app's own callback address (monday.com, Airtable, Intercom and Vercel on September 8): the app registers `https://gunzino.me/openresponses/oauth/callback.html`, which hands the result straight back to the app.

### Fixed

- The model menus on the chat status bar and in request settings list the account's newer models. 2.7 recognized later GPT releases by version number, but only Settings → Model read the account's model list, so GPT-6.1 Sol was missing from the other two menus. The app now asks GET /models once per launch and adds every current general-purpose model the account has that the catalog does not list yet. A model the catalog does not know starts reasoning effort at low, because `none` returns HTTP 400 on models that do not accept it (GPT-6 Astra and GPT-6.1 Sol); 2.7 offered `none` to every model except Astra.
- Settings → Model → Voice opens the voice settings and they stay open. The sheet was attached to a section inside the settings form and closed within seconds, whenever the form redrew (reported on a device September 28, 2026).
- GPT-Live 1 no longer plays on after you talk over it. Live sends no speech-started event and can keep talking while it listens, so with Voice Barge-In on and sound going to headphones or Bluetooth, about 0.2 seconds of your speech pauses the assistant at once. If Live keeps sending audio over the next 0.6 seconds, it was only an "mm-hmm" and playback resumes where it stopped; otherwise the audio still queued on the phone is dropped. On the built-in speaker, where the microphone hears the assistant, playback is unchanged.

### Changed

- Pro reasoning mode is offered for every GPT-5.6 and GPT-6 model, as OpenAI's reasoning guide states ("GPT-5.6 and GPT-6 models support standard and pro reasoning modes", September 29, 2026). 2.7 offered it only for GPT-6 Astra and GPT-5.6 Sol.
- GitHub CI builds and tests with the same Xcode as the App Store archive (Xcode 27.0, 27A266a, on GitHub's `xcode-27` image).
- ARCHITECTURE.md, ROADMAP.md, APP_STORE.md, docs/ROADMAP.md, docs/mcp-discovery.md and the Copilot instructions describe the current code; the 2.7 note on retired models below is corrected.
- Accessibility: every screen the new UI tests audit uses at least 4.5:1 text contrast, the chat toolbar icons are labelled for VoiceOver and have 44-point targets, and at the largest text sizes the message bar no longer pushes the chat wider than the screen (icons show the Large Content Viewer instead). `scripts/ui_tests.sh` runs the audits from a fresh install.

### Removed

- `Localizable 2.xcstrings`, an iCloud conflict copy whose 9 strings were already in `Localizable.xcstrings`.

## 2.7 — released September 25, 2026

Released on the App Store September 25, 2026: 2.7 `READY_FOR_DISTRIBUTION` in App Store Connect (read 11:11 Pacific), build 47 from Xcode Cloud run 47 of `32ca9d0`, submitted September 24 at 20:16 Pacific and released automatically after approval.

**Marketing version:** 2.7. Xcode Cloud assigns the build number. Models, deprecations and endpoints were checked against OpenAI's model catalog, changelog and deprecations pages on September 24, 2026.

### Added

- GPT-6 Sol (`gpt-6-sol`) and GPT-6 Luna (`gpt-6-luna`), released September 22. Both accept reasoning effort `none` through `max`, with `medium` as the default. Before this change the model list hid them, because only catalogued models passed its capability filter.
- GPT Image 2.5 Flare and Sunburst (`gpt-image-2.5-flare`, `gpt-image-2.5-sunburst`), with the `xhigh` and `max` quality levels only these models accept. GPT Image 2 stays selectable.
- Version-aware model recognition: a general-purpose ID of GPT-5.6 or later, such as `gpt-6.1-sol` or `gpt-7-luna`, is treated as a current model, including dated snapshots. Specialized variants (audio, realtime, transcription, image, search, codex, cyber and similar) are excluded, and later releases sort above the current list.

### Changed

- New presets, the API Workbench and onboarding default to GPT-6 Sol ($2 input / $10 output per million tokens) instead of GPT-6 Astra ($10 / $50). Existing presets keep their model.
- New presets generate images with GPT Image 2.5 Flare. Quality is normalized to what the chosen image model accepts, in settings and in every request, so `max` never reaches GPT Image 2.
- MCP tool discovery probes with GPT-6 Luna, the lowest-cost current model.
- The offline model list omits `gpt-5`, `gpt-5-mini`, `gpt-5-nano` and `o3`, whose snapshots shut down December 11, 2026. The account's live model list hides them too, and saving settings that name one moves it to OpenAI's documented replacement (corrected September 28, 2026).
- A voice model saved by an earlier version that is no longer offered, such as `gpt-realtime` or `gpt-realtime-mini` (shutdown January 20, 2027), connects as `gpt-realtime-2.1`.
- API Workbench templates "Astra response" and "GPT Image 2" are now "Basic response" and "Image generation"; saved drafts using the old names restore to the same template. The async-tool and reasoning-update templates pin `gpt-6-astra`, where those features were introduced.
- GitHub CI skips `BrowserLiveSiteTests`, which needs example.com and iana.org, after it failed two unrelated runs on hosted-runner network loss. It still runs locally.

### Added (API coverage pass)

- GPT-Live 1 (`gpt-live-1`) voice sessions over the Live API (`wss://api.openai.com/v1/live/sessions`): `session.start`, `session.input_audio.append`, mute/unmute, `session.output_audio.delta`, input/output transcript deltas, `session.close` and `session.closed`. Transcripts are saved per turn. GPT Realtime 2.1 stays the default. The voice settings screen, previously unreachable, opens from Settings → Model → Voice.
- Responses `moderation` (model plus score/block policy for input and output), `web_search.external_web_access`, `code_interpreter` container `memory_limit`, `image_generation.input_fidelity` and `output_compression`, `file_search.ranking_options.hybrid_search`, and the `fast` and `ultrafast` service tiers. New options live in the optional `modernOptions` container, so presets saved by earlier versions still decode.
- API Workbench endpoints for deleting responses; updating, extending and deleting conversations; models; moderations; embeddings; files; vector stores (including search); containers; batches; Realtime client secrets; and voice consents. DELETE requests require confirmation.

### Removed (shut down or deprecated by OpenAI, checked September 24, 2026)

- Assistants API service, models, the unreachable create-assistant sheet and the Legacy Migration Lab (API shut down August 26, 2026).
- Fine-tuning jobs screen, service, dataset validation and chat-to-dataset export (job creation deprecated; halted for existing customers January 6, 2027).
- Published prompts and the `prompt` request object (`/v1/prompts` shuts down November 30, 2026).
- `user` (replaced by `safety_identifier`), `prompt_cache_retention` (deprecated), Chat Completions-style `modalities`/`audio`, stream `include_usage`, and the include value `computer_call_output.output`, none of which the current Responses reference accepts.
- `web_search_preview` and `computer_use_preview` tools, the `computer-use-preview` model path and deep-research branches. Older saved tool configurations naming the preview types decode to `web_search` and `computer`.
- Capability entries for retired models (o3, o3-mini, gpt-5, gpt-5-mini, gpt-5-nano, gpt-4.1-nano, computer-use-preview) and for `gpt-5.5-mini`/`gpt-5.5-nano`, which are not API models. Retired models are hidden from the model list, and a preset that names one moves to OpenAI's documented replacement when loaded.
- Realtime beta event aliases (`response.audio.delta`, `response.text.delta` and related); the app uses the GA event names.
- Batch endpoint choices limited to endpoints with live models; the default is `/v1/responses`.
- The `input_audio` content part, which the Responses API does not accept. Voice notes recorded with the microphone button are now transcribed with `gpt-transcribe` (`POST /v1/audio/transcriptions`) into the message field for editing; this runs only after the data-sharing notice is accepted and never in Explore Demo.

### Fixed

- `gpt-4o-mini` has its own capability entry; it had relied on the loose prefix rule below.
- Blocked web-search domains reach the model as instructions even when a preset has custom system instructions.
- A preset on a retired model is migrated before computer-use and reasoning settings are checked, so those settings are judged against the replacement model.
- Fine-tuned model IDs (`ft:`) are not treated as retired.
- Only dated snapshots (`-YYYY-MM-DD`) inherit a known family's capabilities. Before, any suffix did, so `gpt-4o-realtime-preview` was treated as `gpt-4o` and `gpt-5.2-codex` as `gpt-5.2`.
- `web_search` filters send only `allowed_domains`; `blocked_domains` is not an API field and is now expressed as instructions only.
- The file-search ranker sends `default-2024-11-15`; earlier builds saved a malformed older ranker ID.
- Moderation checks name `omni-moderation-latest` explicitly.
- Settings registry fields are labeled with their Responses names (`instructions`, `max_output_tokens`, `truncation`, `safety_identifier`, `text.format`).
- Three closures whose `[weak self]` had no effect because an enclosing closure already held `self` strongly (API Workbench socket reader, conversation save completion, voice recorder timer). Xcode 27 reported them.
- `AppleDateUtilities.formatISO8601` is nonisolated, so the Contacts tool can format birthdays off the main actor, which Swift 6 language mode would reject.
- Xcode Cloud runs 42 through 45 archived successfully, then failed at "Preparing build for App Store Connect" because the project still declared 2.6 after 2.6 was released.

## 2.6 — released September 8, 2026

**Marketing version/build:** 2.6 (8). **Baseline:** `855ab3b` / 2.5 (7). [Baseline and release status](docs/releases/v2.6/README.md) · [Full release notes](docs/ReleaseNotes_2.6.0.md).

Released on the App Store September 8, 2026 (evening Pacific): 2.6 `READY_FOR_SALE`, build 41 from Xcode Cloud run 41 of commit `5b270d8`, uploaded 12:14 Pacific. Earlier the same day ASC still showed 2.5/build 4 released and draft 2.6 with no selected build; uploaded build 38 (`bf5a783`) excluded the later fixes and reported missing export compliance. [ASC evidence](docs/releases/v2.6/ASCStatus.md), [delivery](docs/releases/v2.6/Delivery.md).

### Added

- Unified MCP Connections page with native provider browser sign-in, 44 featured entries and paginated live registry search. Multiple accounts can be enabled per chat, renamed and managed independently.
- Authorization-code/PKCE S256, protected-resource/issuer discovery, dynamic registration, secure access/refresh storage, token rotation and reconnect handling. Live registration accepted the native callback for 19 entries; providers requiring setup are explicitly identified.
- Workbench request-draft recovery in Keychain, draft export, replacement confirmation and literal JSON editing without smart quotes.
- Structured-output and custom-function schema validation before HTTP, SSE or WebSocket requests.

- Shared current-model catalog: GPT-6 Astra and GPT-5.6 Sol/Terra/Luna, preserving account discovery, fallback selection, search, and explicit model IDs.
- Current-model reasoning context/pro controls, automatic compaction, hosted shell, and deferred function/MCP lookup through tool search.
- Native foreground response runner for configured function/custom tools, async lookups, programmatic calling, and multi-agent WebSocket execution.
- Acknowledged multi-agent tool-result injection, agent/caller metadata, root-answer separation, activity cards, and retained replay checkpoints.
- API Workbench with editable JSON, HTTP/SSE/WebSocket transport, examples, actual tool-result batches, steering, same-socket continuation, and full terminal response export.
- Workbench operations for input-token counting, standalone compaction, response retrieval/cancellation/input items, and known conversation metadata/items.
- GPT Image 2 controls for action, output compatibility, and up to three partial previews on streaming generation.
- Realtime voice service, microphone recorder/transcription surfaces, inline voice UI, and voice settings during the earlier development cycle; current defaults and multi-turn recovery in September.
- Searchable MCP discovery catalog with schema/annotation display, refresh/cancel, allowed-tool filtering, and last-check information.
- Browser DOM reference system, shared serialized action lane, back/forward/reload, page-state reporting, and explicit execution budgets.
- Developer-lab screens for Batch jobs and fine-tuning during the earlier cycle; complete downloads and reviewed-dataset import in September.
- Dynamic response-settings registry and coverage checks, interactive model selection, inline tool execution status, remote conversation hydration, and richer annotations during the earlier cycle.
- Release dossier, complete source inventory, upgrade guide, validation ledger, live ASC/Cloud reconciliation, and synchronized local store/reviewer/beta copy.
- Documentation corrections for actual settings-reset scope, Keychain storage, hosted MCP data flow and on-device browser execution. These are corrected descriptions of behavior, not new data-deletion or credential-storage features.

### Changed

- MCP approval defaults to asking before tool calls. The new account library migrates existing prompt configurations and refreshes credentials for managed native continuations without attaching them to altered endpoints.
- Normal Notion setup uses hosted MCP account sign-in. Existing direct integration keys remain in legacy management. OAuth token-copying tutorials and fake community endpoints are removed from the connection pages.
- GitHub CI now executes the unit/integration suite and preserves its result bundle. Local build number advances to 39; export-compliance metadata and the native OAuth callback are included in the app plist.
- Reset Prompt Settings and separate voice-session labels now describe their actual scope. Published-prompt retirement is documented as November 30, 2026.

- Model IDs normalize consistently; unsupported/unknown models do not inherit modern capabilities merely by matching a loose prefix.
- Reasoning/verbosity payloads are mapped to their supported nested API fields. Astra omits unsupported sampling settings; compatible earlier models retain sampling when reasoning is disabled.
- Native advanced orchestration is scoped to current-model foreground chat with Computer Use off. Read-only client work can overlap; mutations stay sequential. Async and programmatic modes are mutually exclusive.
- Multi-agent native execution uses WebSockets. Result injection waits for acknowledgment and final completion; hosted-agent token budgets are not represented by client call/round limits.
- Stateless continuation preserves complete opaque context, including reasoning/program/phase/agent fields, instead of reconstructing history solely from visible messages.
- Manual compaction persists and replays the entire compacted output window. Multi-agent automatic compaction remains server-managed.
- Conversation listing shows remote IDs known locally; metadata and item retrieval are separate, paginated operations.
- MCP discovery uses a 35-second deadline, bounded stream/catalog sizes, shared in-flight requests, and a five-minute in-memory cache scoped to connection and credential identity.
- Normal MCP chat no longer requires the former diagnostic turn/label-only health cache. OpenAI owns remote MCP transport negotiation; app-invented session/version headers are removed.
- Browser DOM and screenshot actions share ordering/cancellation. Main-frame navigation requires HTTP/HTTPS without embedded credentials; unsupported downloads fail explicitly.
- Search Style is instruction guidance; preferred page/depth controls are not described as hard hosted-search limits.
- Conversation saves coalesce at 750 ms, write on a serial background queue, and flush at lifecycle boundaries. Image encoding is cached until image replacement.
- Fine-tuning accepts reviewed text-only JSONL, validates ten-example minimum and positive hyperparameters, snapshots selected settings, and labels restricted account availability.
- Notion provider concurrency and linked-database metadata retrieval were reorganized; date formatting and Apple integration concurrency boundaries were tightened.

### Fixed

- Voice capture becoming stuck after the first answer because “Speaking” state blocked further microphone transmission.
- Lost/stale playback completions, unnecessary repeated resampling, mute-induced session disruption, and audio setup/route/interruption handling.
- Duplicate root-level verbosity and other incompatible request parameters producing API rejections.
- Compaction IDs being used as response IDs, partial context replay, and results being applied after a chat switch.
- Deleted text remaining in subsequent remote/raw conversation context.
- Streamed text using a stale message array index after changing conversations or editing message order.
- An active deleted chat being resurrected by cancellation-triggered persistence.
- Two separate root chat controllers loading state and registering background work.
- Save-error handling recursively creating additional messages that would also fail to save.
- Late or duplicate WebKit callbacks completing the wrong operation; interrupted browser actions being replayed; navigation/process failures leaving queues stuck.
- Device-scale screenshots disagreeing with the 440×956 computer coordinate space.
- Ambiguous/stale/obscured browser targets, multiple click/submission dispatches, and input values not being verified.
- Invalid hosted-search `profile` payload and unsupported claims about hard crawl/page controls.
- MCP draft credential fallback, stale catalog identity, incomplete/invalid discovery outcomes, and replay risk after uncertain hosted-tool execution.
- Vector-store files being labeled complete before indexing completed; partial failures disappearing with automatic dismissal.
- Batch result downloads being reduced to a 400-character alert instead of an exportable file; error/partial-output export gaps.
- Fine-tuning immediately uploading an entire chat as one invalid training example.
- Resource lists silently stopping after one page and Notion compaction advancing past discarded items.
- Thirteen lifecycle tests existing on disk but missing from the Xcode test target; stale mocks, async assertions, and missing return/throws declarations in those tests.
- Non-streaming function batches submitting an incomplete first batch before all declared calls were registered. Concurrent duplicate submissions are suppressed; unused reasoning waits are removed.
- Earlier-cycle unsafe decoder unwraps, URL scheme/ordering edge cases, concurrency diagnostics, redundant image work, repeated OCR concatenation, and missing test references.

### Retired or constrained

- Live Assistants API operations are disabled. Saved Assistant JSON import remains for migration to Responses presets.
- Fine-tuning remains conditional on OpenAI account eligibility; it is not a universally available model-customization feature.
- Arbitrary Workbench custom/patch/shell payloads are API testing surfaces, not unrestricted local iPhone execution.
- Browser cancellation cannot undo a website action already received. Unknown outcomes require inspection rather than automatic mutation retry.
- Host-provided API capabilities, private OAuth access, and model visibility remain account/server dependent.

### Validation

- Latest September 8 run: **294 unit/integration tests passed**, zero failures. The earlier 265-test result remains the September 6–7 reliability milestone.
- Includes the earlier restored lifecycle/reliability coverage, nine schema/draft checks and 20 OAuth/account/registry regressions. JSON fixture ordering and WebKit fixture return values were made deterministic during validation.
- Signed iPhone build, install, launch, running-process check, and four-file SHA-256 persistence comparison passed.
- Prior bounded live probes cover models, request schemas, WebSockets/steering, async/programmatic/multi-agent fixtures, image generation, compaction, Realtime sessions/two synthetic turns, public MCP discovery/cache, and hosted web search.
- Paid Batch/fine-tuning jobs, private-provider OAuth, arbitrary third-party browser flows, physical-device voice acoustics, and App Store distribution are not all covered by those probes. [Detailed evidence and limits](docs/releases/v2.6/Validation.md).

## 2.5 — source baseline

`de7df81` sets version 2.5/build 7 on June 19, 2026. `855ab3b` is the last source state still labeled 2.5 before staging 2.6. The baseline already includes core Responses chat, browser/web/file tools, attachments, Apple and Notion integrations, Keychain storage, Explore Demo, first-send consent, and conversation scaffolding. Security/build fixes between those two commits are described in the [inventory chronology](docs/releases/v2.6/SourceInventory.md); no App Store ship date is inferred.
