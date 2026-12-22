# OpenResponses Pro

A one-time, non-consumable In-App Purchase added in 3.1 (Gunnar, 2026-11-21: "an unlock and what to unlock, do all of it"). The app stays bring-your-own-key and needs no server. **Status, 2026-11-23:** live on the App Store with iOS 3.1 (In-App Purchase `6838132013` `APPROVED`, iOS 3.1 `READY_FOR_SALE`); the Mac app, which shares the purchase, went live the same day (macOS 3.1 build 60). Purchase version 2 (the 3.3 text and the promotional image) was approved with 3.3, live 2026-12-22.

## What Pro unlocks, and what stays free

Rule: nobody loses anything. Everything in 2.9 and 3.0 stays free. Only features new in 3.1 are behind Pro (decided before 3.1 was released, so no shipped feature was ever locked). 3.3 adds two extras that are new and Pro-only from their first release (approved by Gunnar on 2026-12-19); nothing free moved, and the price is unchanged.

| Feature | New in | Pro? | Where it's gated |
| --- | --- | --- | --- |
| Shortcuts and Siri: Ask OpenResponses, New Chat | 3.1 | Yes | `ShortcutAsk.requirePro` throws the locked message and queues the Pro sheet (3.3); `NewChatIntent.perform` opens the app on the Pro sheet instead of the chat |
| Shortcuts: Get Last Answer | 3.3 | Yes | `ShortcutAsk.requirePro`, the same gate |
| Conversation cost: "Estimated cost" under each answer and in Export & Import > Conversation Metadata | 3.3 | Yes | `MessageMetadataView.costRow` and `ConversationExportView` show "Estimated cost · Pro" with a lock and open the Pro sheet. Token counts stay free |
| Share to OpenResponses (share sheet) | 3.1 | Yes | `ShareView` shows a Pro message and only Close, and queues the Pro sheet (3.3); `ShareModel.save` refuses |
| 12-hour prompt cache lifetime | 3.1 | Yes | Request Options shows "12 hours (Pro)" with a lock and opens the Pro sheet; `OpenAIService` sends a saved 12-hour lifetime only with Pro (`ProAccess.allowedCacheTTL`) |
| Service tier picker | 3.0 | No | |
| GPT-6.2 Sol and Astra, GPT-6.1 Terra | 3.1 | No | Models stay free: the person pays OpenAI for them |
| GPT-6.2 instruction placement, service tiers filtered per model, blocked domains as an API filter, misalignment stops, retired-model moves, Connectors and source-preview fixes | 3.1 | No | Fixes and API updates |
| The Mac app (native macOS) | 3.1 | No | One purchase covers iPhone, iPad and Mac (one bundle ID, universal purchase) |

Price: USD 4.99 (Gunnar, 2026-11-21), chosen after the session data below. Changeable in App Store Connect at any time.

| Measure (App Store Connect analytics, opted-in users only, MONTHLY grain) | OpenResponses | OpenIntelligence |
| --- | --- | --- |
| Sessions, August to October 2026 | 275 | 589 |
| Minutes, August to October 2026 | 229 | 3,551 |
| Average session | about 50 seconds | about 6 minutes |
| First downloads, October 2026 | 67 | |

## How it works

- `ProAccess` (`OpenResponses/Core/Services/ProAccess.swift`), compiled into the app and the share extension: product ID `Gunndamental.OpenResponses.pro`, the features, the entitlement rule, and the unlocked flag in the App Group's defaults (`group.Gunndamental.OpenResponses`, key `proUnlocked`), which the share extension reads.
- `ProStore` (`OpenResponses/Core/Services/ProStore.swift`), app only: StoreKit 2. Watches `Transaction.updates` from launch, reads `Transaction.currentEntitlements` (refunded and revoked purchases are left out), records the result. Restore Purchases calls `AppStore.sync()`, which only runs from a tap because it shows an App Store sign-in. StoreKit reference read on developer.apple.com 2026-11-21.
- `ProPaywallView`: what Pro unlocks, the price from the App Store (`Product.displayPrice`), Buy (`@Environment(\.purchase)`, the SwiftUI purchase action), Restore Purchases. Opened from Settings > OpenResponses Pro and from any locked feature.
- A shortcut checks the cached flag and, when it says locked, asks StoreKit directly before refusing, so a purchase made on another device works before the app has run.
- App Review Guideline 3.1.1 (read 2026-11-21): unlocking features must use In-App Purchase, and restorable purchases need a restore mechanism. Both are met.

## Conversation cost (3.3)

`ModelPricing` (`OpenResponses/Core/Models/ModelPricing.swift`) holds OpenAI's Standard prices per one million tokens for the 24 models in `ModelCatalog.json` (`current` and `earlier`), read from https://developers.openai.com/api/docs/pricing on 2026-12-19, and turns an answer's saved token counts into dollars.

- Ordinary input is `input - cached - written` (the API's `input_tokens` includes both; prompt caching guide, read 2026-12-19). Cached tokens use the cached-input price, 30-minute writes the "30m write" price and 12-hour writes the "12h write" price. Where the page lists no cached or write price, the input price is used.
- A request over 272,000 input tokens uses the page's Long rates for all of its input and output.
- An answer saves the model that produced it and its 12-hour cache writes with its counts (`TokenUsage.model`, `TokenUsage.cacheWrite12h`, both optional). Answers saved before 3.3 have no model and show no cost; a conversation's total then says "for 3 of 5 answers".
- Not included: Fast, Ultrafast, Flex and Batch rates (Standard is assumed), the regional surcharge, tool call fees and image generation. The export sheet's footnote says so, and every figure is labeled "Estimated cost".
- The table is built into the app. When OpenAI changes a price or the catalog gains a model, update the table and its read date; `ProExtrasTests.testEveryCatalogModelHasAPrice` fails for a catalog model without a price.

| Model | Input | Cached input | 30m write | 12h write | Output | Long: input / cached / 30m / 12h / output |
| --- | --- | --- | --- | --- | --- | --- |
| gpt-6.3-astra, gpt-6.2-astra | 8.00 | 0.40 | 10.00 | 20.00 | 40.00 | 16.00 / 0.80 / 20.00 / 40.00 / 60.00 |
| gpt-6.2-sol, gpt-6.1-sol | 2.00 | 0.10 | 2.50 | 5.00 | 10.00 | 4.00 / 0.20 / 5.00 / 10.00 / 15.00 |
| gpt-6.1-terra | 1.00 | 0.05 | 1.25 | 2.50 | 5.00 | 2.00 / 0.10 / 2.50 / 5.00 / 7.50 |
| gpt-6-luna | 0.10 | 0.01 | 0.125 | 0.25 | 0.50 | 0.20 / 0.02 / 0.25 / 0.50 / 0.75 |
| gpt-6-astra | 10.00 | 1.00 | 12.50 | 25.00 | 50.00 | 20.00 / 2.00 / 25.00 / 50.00 / 75.00 |
| gpt-6-sol | 2.00 | 0.20 | 2.50 | 5.00 | 10.00 | 4.00 / 0.40 / 5.00 / 10.00 / 15.00 |
| gpt-5.6-sol | 5.00 | 0.50 | 6.25 | 12.50 | 30.00 | 10.00 / 1.00 / 12.50 / 25.00 / 45.00 |
| gpt-5.6-terra | 2.00 | 0.20 | 2.50 | 5.00 | 12.00 | 4.00 / 0.40 / 5.00 / 10.00 / 18.00 |
| gpt-5.6-luna | 0.20 | 0.02 | 0.25 | 0.50 | 1.20 | 0.40 / 0.04 / 0.50 / 1.00 / 1.80 |
| gpt-5.5 | 5.00 | 0.50 | | | 30.00 | 10.00 / 1.00 / / / 45.00 |
| gpt-5.5-pro, gpt-5.4-pro | 30.00 | | | | 180.00 | 60.00 / / / / 270.00 |
| gpt-5.4 | 2.50 | 0.25 | | | 15.00 | 5.00 / 0.50 / / / 22.50 |
| gpt-5.4-mini | 0.75 | 0.075 | | | 4.50 | |
| gpt-5.4-nano | 0.20 | 0.02 | | | 1.25 | |
| gpt-5.2 | 1.75 | 0.175 | | | 14.00 | |
| gpt-5.2-pro | 21.00 | | | | 168.00 | |
| gpt-5.1 | 1.25 | 0.125 | | | 10.00 | |
| gpt-4.1 | 2.00 | 0.50 | | | 8.00 | |
| gpt-4.1-mini | 0.40 | 0.10 | | | 1.60 | |
| gpt-4o | 2.50 | 1.25 | | | 10.00 | |
| gpt-4o-mini | 0.15 | 0.075 | | | 0.60 | |

## Where the app mentions Pro (3.3)

Until 3.3, Pro showed only in Settings and where a locked feature was tapped. The first purchase (2026-12-14, Belgium) came
from someone who had used the app for 32 days, and in the 25 days after Pro went on sale the app had 66 first-time
downloads and 1 purchase (~/ASC archive, read 2026-12-18). 3.3 adds two places, at Gunnar's word (2026-12-18: "Add both
to 3.3"):

- **One line in the chat, once** (`ProTipService`, `ChatView.proTipLine`). After the third answer that finished cleanly
  with the person's own key, counted from 3.3 on, a line above the message field says what Pro adds and its price from the
  App Store, with See Pro and Close. Marked shown the moment it appears and never shown again on that device. Never while
  Pro is unlocked, in Explore Demo or under tests, and never on the answer that also asks for a rating; it waits for the
  next clean answer. It goes away on Close, on See Pro or when the next message is sent. "Clean" is
  `ReviewPromptService.outcome`, so both count the same answers. On the Mac it names only the Shortcuts app (no share
  extension there, and no App Shortcuts phrases for Siri). A screenshot mode, when it is added, has to keep it hidden.
- **Purchases started on the App Store** (`ProStore.receive`). With Pro promoted on the product page, a purchase the person
  starts there arrives in `PurchaseIntent.intents` (iOS 16.4, macOS 14.4; the Mac app's minimum is 14.0, so it listens only
  from 14.4). Per Apple's "Supporting promoted Apple In-App Purchases in your app" (read 2026-12-18): it is completed with
  `purchase(options:)`; one made while onboarding is open is held and completed when onboarding ends; when Pro is already
  unlocked nothing is bought and the Pro sheet says so. After a purchase the Pro sheet shows the result. Apple requires this
  code before an In-App Purchase can be promoted. The promotion itself (a promotional image, then turning it on under App
  Store Promotions) is set up in App Store Connect and is not done yet.

3.3 also changes what the existing places say (Gunnar approved copy and placement changes on 2026-12-19):

- **Locked features lead somewhere.** The share sheet's locked screen and a locked Ask OpenResponses (and the two new actions) call `ProAccess.requestPaywall`, and `ContentView.showPendingPaywall` shows the Pro sheet when the app next comes forward. The message: "<feature> is part of OpenResponses Pro, a one-time purchase. Open OpenResponses and the Pro page will be waiting."
- **The Pro sheet** (`ProPaywallView`): header "One purchase, no subscription, for iPhone, iPad and Mac. Everything that's free today stays free, and you keep using your own OpenAI key."; four feature rows (`ProAccess.Feature.listed`; the Mac's list leaves out the share sheet); under the button, "Paid once to Apple. Restore Purchases brings it back on your other devices with the same Apple Account."
- **Settings**: the row's value is the App Store price plus "once" ("$4.99 once"), "Shortcuts, Share" until the price loads, "Unlocked" with Pro. Settings search finds OpenResponses Pro, Siri, Shortcuts, Share Sheet (not on the Mac) and Conversation Cost, and opens the Pro sheet.
- **The line in the chat**: "Ask from Siri or the Action button, or share into a chat from any app. That's OpenResponses Pro, $4.99 once." On the Mac: "Ask from the Shortcuts app. That's OpenResponses Pro, $4.99 once."
- **The locked cost rows**: "Estimated cost · Pro" under an answer and in the export sheet, shown only where a cost can be computed.

To try an App Store purchase by hand on a device (Apple's "Testing promoted Apple In-App Purchases", read 2026-12-18):
open `itms-services://?action=purchaseIntent&bundleId=Gunndamental.OpenResponses&productIdentifier=Gunndamental.OpenResponses.pro`
from an email or a message to yourself. The app opens and receives the purchase as if it had been started on the App Store.

## Local testing

`Config/OpenResponsesPro.storekit` holds the product at USD 4.99. `ProAccessTests` (end of `OpenResponsesTests/OpenAIServiceTests.swift`) loads it with `SKTestSession(contentsOf:)`, buys, checks the unlock and the shared flag, refunds and checks the lock. `ProExtrasTests` (same file, 3.3) pins the cost arithmetic (cached tokens, cache writes, long context, an unknown model), that every catalog model has a price, and the two new shortcuts' text handling. `ProTipServiceTests` and the App Store purchase tests (end of `OpenResponsesTests/OpenAIServiceTests.swift`, 3.3) pins the one line's rules and runs an App Store purchase through `ProStore.receive`: held during onboarding, completed after, and not charged again once unlocked. To try the sheet by hand in Xcode: Product > Scheme > Edit Scheme > Run > Options > StoreKit Configuration > `OpenResponsesPro.storekit`. The shared scheme does not set it, so a build from the command line asks the real App Store.

## App Store Connect: created 2026-11-22

Created through the App Store Connect API at Gunnar's word (2026-11-22: "Yes, create it"): In-App Purchase id `6838132013`, en-US localization, a USD 4.99 manual price in the USA base territory (proceeds USD 4.24; Apple equalizes the other territories), and availability in all 175 territories with new territories on. Review screenshot (Gunnar, 2026-11-22: "Yes, capture it"): the Pro sheet showing "Unlock for $4.99", run from Xcode with the scheme's StoreKit file on the iPhone 17 Pro Max simulator, saved as `docs/releases/v3.1/screenshots/pro-review-iphone.png` and uploaded (asset state COMPLETE). Read back after it: state `READY_TO_SUBMIT`. API reference read on developer.apple.com 2026-11-22; the `${local-id}` form for the inline price comes from OpenIntelligence's `scripts/schedule_sale.py`.

It was attached to iOS 3.1 as the second item of review submission 639883b0 on 2026-11-22 (a first In-App Purchase is reviewed with a new app version) and approved with it on 2026-11-23. The fields as entered:

| Field | Value |
| --- | --- |
| Type | Non-Consumable |
| Reference name | OpenResponses Pro |
| Product ID | `Gunndamental.OpenResponses.pro` (must match `ProAccess.productID`) |
| Price | USD 4.99 |
| Family Sharing | Off |
| Display name (en-US) | OpenResponses Pro |
| Description (en-US, 55 characters max) | Shortcuts, Siri, the share sheet and a 12-hour cache. |
| Review screenshot | The Pro sheet in the simulator (Settings > OpenResponses Pro) |
| Review notes | One-time unlock for the 3.1 features that run outside the chat: the Ask OpenResponses and New Chat shortcuts, the share sheet entry, and the 12-hour prompt cache lifetime. Everything else is free. Settings > OpenResponses Pro has Buy and Restore Purchases. |

Approved with iOS 3.1 on 2026-11-23. A later change to the product's text or price is made in App Store Connect; text changes go to review with the next app version.
