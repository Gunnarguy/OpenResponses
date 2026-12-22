# OpenResponses

<p align="center">
  <img src="OpenResponses/Resources/Assets/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" alt="OpenResponses app icon" width="128" height="128">
</p>

<p align="center">
  <strong>SwiftUI developer client for the OpenAI Responses API and the successor to OpenAssistant.</strong>
</p>

<p align="center">
  <a href="https://apps.apple.com/app/apple-store/id6757338355?pt=127101782&ct=GitHub_Repo&mt=8">
    <img alt="Download on the App Store" src="https://img.shields.io/badge/App%20Store-Download-0D96F6?style=for-the-badge&logo=appstore&logoColor=white">
  </a>
  <img alt="Swift" src="https://img.shields.io/badge/Swift-5%20language%20mode-F05138?style=for-the-badge&logo=swift&logoColor=white">
  <img alt="iOS" src="https://img.shields.io/badge/iOS-17%2B-111827?style=for-the-badge&logo=apple&logoColor=white">
  <img alt="License" src="https://img.shields.io/badge/License-MIT-10B981?style=for-the-badge">
</p>

## Version 3.3

Version 3.3 adds Ask Before Switching Models (Settings → Model & Reasoning, off by default). When OpenAI retires a model, the app moves a preset to its replacement on its own; with this setting on, the model stays, and a send waits with the draft in the box until you keep the old model (while OpenAI still serves it), switch, or cancel. 3.3 also lists GPT-6.3 Astra and sends it requests without pro reasoning mode, which that model lacks. OpenResponses Pro gets two more things at the same price: an estimated cost in dollars under each answer and for each conversation, and one more Shortcuts action, Get Last Answer. See the [3.3 release notes](docs/ReleaseNotes_3.3.0.md) and the [changelog](CHANGELOG.md).

**App Store, checked December 22, 2026:** 3.3 is live on iPhone and iPad (build **69**) and on the Mac (build **74**), released December 22, 2026.

## Version 3.2

Version 3.2 lets you turn off the web pages that load under an answer (Settings → Tools → Search → Web page previews, from [issue #78](https://github.com/Gunnarguy/OpenResponses/issues/78)); with it off, links stay in the text and the pages aren't loaded. On the Mac, Take Photo is gone from the attachment menu. On iPhone and iPad, 3.2 is the first build with the code shared with the native Mac app. See the [3.2 release notes](docs/ReleaseNotes_3.2.0.md).

It went live December 2, 2026 as build **59** on iPhone and iPad and build **61** on the Mac.

## Version 3.1

Version 3.1 adds GPT-6.2 and takes OpenResponses outside the chat. GPT-6.2 Sol is the default for new presets, with GPT-6.2 Astra and GPT-6.1 Terra in every model menu, and on GPT-6.2 the system prompt goes in as a developer message the API can cache. "Ask OpenResponses" answers from Siri, Spotlight, the Action button or the Shortcuts app without opening the app, "New Chat in OpenResponses" opens a chat with your text and files in it, and the share sheet takes text, links, images and files into a new chat, unsent. Those and a 12-hour prompt cache lifetime are **OpenResponses Pro**, a one-time USD 4.99 purchase (Settings → OpenResponses Pro); everything that was already in the app stays free, and so do the new models and fixes. 3.1 is also the first version on the Mac, as a native macOS app. See the [3.1 release notes](docs/ReleaseNotes_3.1.0.md) and the [changelog](CHANGELOG.md).

It went live November 23, 2026 as build **57** on iPhone and iPad (the Xcode Cloud run 57 archive of commit `3c59e7f`) and build **60** on the Mac. One Pro purchase covers iPhone, iPad and Mac.

## Version 3.0


Version 3.0 adds a screen for OpenAI's Decisions API (`POST /v1/decisions`): **Settings → Decisions (under Developer)**. Write some text or add a photo, ask yes-or-no, choice and score questions, and read back a probability for each answer instead of a written reply. It runs on `gpt-6-luna`, the only model Decisions accepts, and only the input is billed ($0.10 per million tokens). The API Workbench has a matching "Create decision" endpoint. 3.0 also fills in a function call's step with its arguments while the model writes them, and Calendar and Reminders accept dates and times with no time-zone offset. It is also the first version that asks for an App Store rating, with Apple's own sheet after a finished answer, and About has a "Rate OpenResponses" link. See the [3.0 release notes](docs/ReleaseNotes_3.0.0.md) and the [changelog](CHANGELOG.md). It went live November 20, 2026 as build **56**, the Xcode Cloud run 56 archive of commit `2b70581`.

## Version 2.9

Version 2.9 is about seeing what the assistant is doing while it uses its tools. Each tool step shows a spinner while it works and says Completed or Failed when it's done, steps have their real names (Code Interpreter instead of `code_interpreter_call`), and a Code Interpreter step shows the Python it ran. A chart from Code Interpreter shows once, each file it makes is listed once, and reasoning summaries show their formatting instead of raw asterisks. See the [2.9 release notes](docs/ReleaseNotes_2.9.0.md) and the [changelog](CHANGELOG.md). It went live October 2, 2026 as build **54**, the Xcode Cloud run 54 archive of commit `baff2fc`.

## Version 2.8

Version 2.8 adds GPT-6.1 Sol, lists new OpenAI models on its own with settings read from OpenAI's docs pages, runs Python on the device after you approve each run, searches conversations by meaning on the device, signs in to MCP providers that refuse the app's own callback, stops GPT-Live when you talk over it, and holds 4.5:1 text contrast and 44-point tap targets on the chat, Settings and Conversations screens. See the [2.8 release notes](docs/ReleaseNotes_2.8.0.md) and the [changelog](CHANGELOG.md). It went live September 30, 2026 as build **51**, the Xcode Cloud run 51 archive of commit `ab87186`.

## Version 2.7

Version 2.7 adds GPT-6 Sol and GPT-6 Luna, GPT Image 2.5 Flare and Sunburst with X-High and Max quality, and version-aware recognition of later general-purpose GPT releases. See the [2.7 release notes](docs/ReleaseNotes_2.7.0.md).

## Version 2.6 documentation

The [complete v2.5 → v2.6 release dossier](docs/releases/v2.6/README.md) covers the full source comparison, [What’s New](docs/ReleaseNotes_2.6.0.md), [changelog](CHANGELOG.md), technical behavior, upgrade steps, validation, and store/reviewer copy. Its [129-file inventory](docs/releases/v2.6/SourceInventory.md) includes committed work and the September implementation changes.

## Overview

OpenResponses is a native SwiftUI Playground for OpenAI Responses API. It functions as a mobile developer playground and testing workspace, exposing low-level model parameters, tool execution, token-level streaming data, and raw request visibility without hiding the API behind a custom proxy layer.

* **Target Audience:** AI engineers, prompt designers, and developers needing direct client-to-API control.
* **Core Problem Solved:** Lack of visibility in standard AI interfaces. OpenResponses exposes raw token counters, network statuses, expandable reasoning summaries for supported reasoning models, and outbound/inbound JSON payloads.
* **Technical Characteristics:** Direct client-to-endpoint connections, local document parsing (with Vision OCR), and sandboxed browser automation loops.
* **Feature Tiers:** 
  * **Core Playground**: Responses API (Chat, Tool Calling, Vision, Models)
  * **Developer Lab**: Batch API, Decisions API
* **Product Lineage:** OpenResponses is the active evolution of Gunnar Hostetler's API-tooling work and supersedes the older OpenAssistant Assistants API client.

---

## Product Snapshot

| Dimension | Detail |
|---|---|
| Platform | iOS 17.0+ and iPadOS 17.0+ (iPhone and iPad); macOS 14.0+ (native Mac app, since 3.1) |
| Language | Swift |
| UI | SwiftUI |
| Architecture | MVVM-S |
| Primary APIs | OpenAI Responses API, OpenAI Decisions API, Notion API, EventKit, Contacts |
| Storage | Keychain, sandboxed JSON files |
| Price | Free; OpenResponses Pro is a one-time USD 4.99 In-App Purchase for Shortcuts and Siri, the share sheet, the 12-hour prompt cache and conversation cost in dollars |
| App Store | [Download](https://apps.apple.com/app/apple-store/id6757338355?pt=127101782&ct=GitHub_Repo&mt=8) |
| Status | Active |
| License | [MIT](LICENSE) |

---

## Key Capabilities

* **Direct API Connections:** Outbound HTTPS traffic routes directly from the iOS client to OpenAI and Notion endpoints without intermediate proxy servers.
* **Asynchronous SSE Streaming:** Uses Swift Concurrency (`AsyncThrowingStream`) to parse Server-Sent Events line-by-line, dispatching UI updates to the `@MainActor` to avoid layout race conditions.
* **Realtime Voice WebSockets:** Includes Voice Mode using `wss://` for bi-directional 24kHz PCM16 audio streaming (Direct BYOK WebSocket mode).
* **Developer Labs:** Batch job management with complete output/error exports, defaulting to the Responses endpoint. Decisions (3.0) asks typed questions about text or a photo and shows the probability of each answer. Assistants, fine-tuning and published prompts were removed in 2.7 after OpenAI shut them down or deprecated them.
* **Outside the Chat (3.1, OpenResponses Pro):** App Intents for Shortcuts, Siri, Spotlight and the Action button ("Ask OpenResponses" returns an answer as text; "New Chat in OpenResponses" opens an unsent chat; "Get Last Answer", since 3.3, returns the last answer from the device), a share extension that hands text, links, images and files to the app through an App Group, and the 12-hour prompt cache lifetime in Request Options. See [Shortcuts, share sheet and Mac](docs/share-shortcuts-mac.md) and [OpenResponses Pro](docs/pro-purchase.md).
* **Secure Keychain Storage:** API keys, Notion tokens, and custom Model Context Protocol (MCP) headers are stored inside the secure iOS Keychain. Request inspection/logging includes targeted credential redaction; keys are transmitted to the relevant service when needed for authentication.
* **On-device Browser Automation:** Persistent WKWebView with serialized DOM and screenshot actions, precise element references, cancellation, deadlines, and per-turn limits. Pending computer safety checks pause both tool paths. See [browser execution](docs/browser-execution.md).
* **Local Ingestion & OCR:** Extracts text from PDFs using `PDFKit` and recognizes text in image attachments using the native `Vision` OCR framework locally on-device.
* **Observability Tools:** Includes inline collapsible reasoning panels, live connection monitors, and a Request Inspector rendering raw JSON payloads.

---

## How It Works

The following flowchart outlines the request lifecycle, tool branches, and approval gates:

```mermaid
flowchart TD
    A[Compose request] --> B[Send to Responses API]
    B --> C[Read response events]
    C --> D{Execution owner}
    D -->|Hosted tools| E[OpenAI executes configured tools] --> C
    D -->|Client tool| F[Check enabled handler and execution rules]
    F --> G[Execute and return actual result] --> B
    D -->|Computer safety check| S[Pause for turn-scoped user decision]
    S -->|Allow| G
    S -->|Deny| X[Cancel pending work]
    D -->|Completed| H[Render answer, summaries and artifacts]
```

---

## Architecture

The codebase separates views from network and system frameworks using the MVVM-S pattern:

```mermaid
flowchart LR
    View[SwiftUI Views] <--->|Observe state| VM[ChatViewModel]
    VM <--->|Request completions| Services[Response runners / OpenAIService / ComputerService]
    Services -.->|Authenticate| Keychain[iOS Keychain]
    Services <--->|API Payload| OpenAI[OpenAI Responses API]
```

*For a detailed layer-by-layer system map and data flow boundaries, see [ARCHITECTURE.md](ARCHITECTURE.md).*

---

## Core Workflows

The local file conversion and ingestion workflow converts attachments prior to payload transmission:

```mermaid
flowchart TD
    A[Select file attachment] --> B[FileConverterService evaluates extension]
    B --> C{Format?}
    C -->|PDF| D[PDFKit extracts text] --> G[Pack into prompt payload]
    C -->|Image| E[Vision OCR recognizes text] --> G
    C -->|Text| F[Read raw content] --> G
    G --> H[Transmit request payload to OpenAI]
```

---

## Data Flow

Data boundaries separate on-device storage, Keychain secrets, and third-party APIs:

```mermaid
flowchart TD
    Keychain[(Keychain)] -.->|inject headers| API
    Disk[(Local Disk JSON)] <--->|load/save history| UI[User Interface]
    UI -->|direct HTTPS request| API[OpenAI / Notion APIs]
    API -->|SSE Stream| UI
```

---

## File Entry Points

| Concern | Files | Responsibility |
| :--- | :--- | :--- |
| **App Entry** | [OpenResponsesApp.swift](OpenResponses/App/OpenResponsesApp.swift) | Initial bootstrapping and startup migrations. |
| **DI Container** | [AppContainer.swift](OpenResponses/App/AppContainer.swift) | Service locator for dependency injection. |
| **Main UI** | [ContentView.swift](OpenResponses/App/ContentView.swift) | Navigation shell and tab container. |
| **Chat View** | [ChatView.swift](OpenResponses/Features/Chat/Views/ChatView.swift) | Chat rendering and text/attachment inputs. |
| **Chat ViewModel** | [ChatViewModel.swift](OpenResponses/Features/Chat/ViewModels/ChatViewModel.swift) | Session state management, settings, and tool approvals. |
| **OpenAI Client** | [OpenAIService.swift](OpenResponses/Core/Services/OpenAIService.swift) | Payload assembly and SSE stream parsing. |
| **Keychain Storage** | [KeychainService.swift](OpenResponses/Core/Services/KeychainService.swift) | Secure credentials management. |
| **Browser Automation** | [ComputerService.swift](OpenResponses/Core/Services/ComputerService.swift) | Sandboxed browser automation and capture loops. |
| **File Extraction** | [FileConverterService.swift](OpenResponses/Core/Services/FileConverterService.swift) | On-device file conversions and OCR text recognition. |
| **Notion Client** | [NotionService.swift](OpenResponses/Core/Services/NotionService.swift) | Direct Notion workspace database integrations. |
| **Decisions** | [DecisionsModels.swift](OpenResponses/Core/Models/DecisionsModels.swift), [DecisionsView.swift](OpenResponses/Features/Settings/Views/DecisionsView.swift) | `POST /v1/decisions` request building, validation, answer decoding and the playground screen. |

---

## Configuration

The configurations map to `UserDefaults` (for preferences) or the secure Keychain (for keys).

| Setting | Storage | Default | Required | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **OpenAI API Key** | Keychain (`openAIKey`) | None | **Yes** | Authenticates all OpenAI network requests. |
| **Notion Token** | Keychain (`notionApiKey`) | None | No | Authenticates Notion integration requests. |
| **Model Selection** | `UserDefaults` | `gpt-6.2-sol` | **Yes** | Responses model; GPT-6.3 Astra (from 3.3), GPT-6.2 Sol and Astra, GPT-6.1 Terra and Sol, GPT-6 Sol, Astra and Luna and the GPT-5.6 family are built in, and the model menus also list later general-purpose releases the account can use, with settings read from OpenAI's docs pages. |
| **Reasoning Effort** | `UserDefaults` | `medium` | No | Configures model-aware effort choices; current models also expose higher efforts where supported. |
| **Web Search** | `UserDefaults` | `true` | No | Toggles OpenAI web search capabilities. |
| **Code Interpreter** | `UserDefaults` | `true` | No | Toggles OpenAI sandboxed Python containers. |
| **Computer Use** | `UserDefaults` | `false` | No | Toggles local browser automation tool. |
| **Notion Integration** | `UserDefaults` | `true` | No | Toggles Notion tool access. |
| **Apple Integrations** | `UserDefaults` | `true` | No | Toggles Calendar, Reminders, and Contacts access. |

---

## September 2026 API refresh

The playground now includes a shared current-model catalog, Astra-compatible reasoning controls, GPT Image 2, current Realtime transcription and voices, opt-in automatic compaction, persisted reasoning, pro reasoning, hosted shell, and deferred function/MCP loading through tool search. Saved presets keep working; a preset on a retired model moves to OpenAI's documented replacement (2.7).

Native chat now executes configured function/custom tools, Astra async lookups, programmatic tool calls, and multi-agent responses. Multi-agent uses WebSocket result injection so waiting agents can resume immediately. Read-only calls can overlap; writes run sequentially. Root answers, subagent activity, tool results, and image previews appear in the chat. Interrupted turns preserve known results and mark uncertain outcomes without automatically retrying writes. MCP configuration is available again. These orchestration features apply to current-model foreground requests with Computer Use disabled.

**Settings → Model → API Workbench** exposes editable requests over HTTP, SSE, and persistent Responses WebSockets. It includes steering, tool-result batches and live injection, full response export, input token counting, standalone compaction, response retrieval/cancellation/input items, and conversation retrieval/items. Examples cover asynchronous functions, custom text tools, programmatic tool calling, hosted shell, image generation, apply patch, and the multi-agent beta, and "Create decision" sends a Decisions API request (3.0). Workbench client tools use actual results supplied by the user; native chat executes its configured tools.

Manual chat compaction preserves the complete returned output window, including opaque items, then replays it on the next turn. It never treats a compaction ID as a response ID. The workbench displays unknown events and exports the complete final response; its on-screen event preview is bounded.

Current API contracts and verification details are recorded in [API refresh notes](docs/api-refresh-2026-09.md). These are source/build capabilities, not an App Store deployment claim.

**Settings coverage:** The shared `ResponseSettingsRegistry` and modern response controls expose saved prompt settings. Request mapping is model-aware: verbosity/reasoning use nested API fields, unsupported sampling is omitted, and preset names remain local metadata. See the [technical settings table](docs/releases/v2.6/TechnicalChanges.md) for current defaults and execution constraints.

---

## Build & Run

### Local Setup
1. **Clone the Repository:**
   ```bash
   git clone https://github.com/Gunnarguy/OpenResponses.git
   cd OpenResponses
   ```

2. **Open in Xcode:**
   ```bash
   open OpenResponses.xcodeproj
   ```

3. **Requirements:**
   * Xcode 16.1 or newer.
   * iOS 17.0+ deployment target.
   * Active OpenAI API key.

4. **API keys:** Enter your OpenAI API key in Settings. To use Notion, a new user connects it by signing in under Settings → MCP; an existing integration token can be managed under Settings → Tools. Keys and tokens are stored in the Keychain.

---

## Testing

| Test Type | Command / Procedure | Expected Result |
| :--- | :--- | :--- |
| **Build Target** | Build project in Xcode (`Cmd+B`) | Compilation completes with no errors. |
| **Unit/integration tests** | Use an available simulator and the command in the [validation ledger](docs/releases/v2.6/Validation.md). | Latest implementation run (October 1, 2026): 343 tests, zero failures, 3 skipped. |
| **Secret Scan** | `python3 scripts/secret_scan.py` | CLI tool returns success with no keys detected. |
| **Preflight check** | `bash scripts/preflight_check.sh` | Confirms Info.plist privacy descriptions are present. |

---

## Privacy & Security

OpenResponses operates under a local-first threat model:
* **Network boundaries:** The device contacts configured API providers over HTTPS or secure WebSockets. Hosted tools, including MCP, may contact their configured services from OpenAI infrastructure.
* **Keychain Storage:** Storing API keys securely in the iOS Keychain.
* **Opt-In Safety Notice:** Requires explicit user confirmation prior to sending the first completions payload.

For details, refer to [SECURITY.md](SECURITY.md) and [PRIVACY.md](PRIVACY.md).

---

## Documentation

| Document | Purpose |
|---|---|
| [2.6 release dossier](docs/releases/v2.6/README.md) | Complete release documentation and evidence index |
| [Changelog](CHANGELOG.md) | Every release since 2.5, with its tests |
| [Architecture](ARCHITECTURE.md) | System design, data flow, and service boundaries |
| [Security](SECURITY.md) | Secret handling, local storage, and release checks |
| [Privacy](PRIVACY.md) | Data storage, API transmission, and user controls |
| [Roadmap](ROADMAP.md) | Current status, planned work, and known gaps |
| [App Store Notes](APP_STORE.md) | App Store metadata, review notes, and release checklist |
| [Case Study](docs/CASE_STUDY.md) | Engineering retrospective and implementation notes |
| [Contributing](CONTRIBUTING.md) | Local development setup and contribution guidelines |
| [Release Notes (v2.8.0)](docs/ReleaseNotes_2.8.0.md) | Summary of changes, fixes, and updates in version 2.8.0 |
| [Release Notes (v2.9.0)](docs/ReleaseNotes_2.9.0.md) | Summary of version 2.9.0 |
| [Release Notes (v3.0.0)](docs/ReleaseNotes_3.0.0.md) | Summary of version 3.0.0 |
| [Release Notes (v3.1.0)](docs/ReleaseNotes_3.1.0.md) | Version 3.1.0: Pro, Shortcuts, the share sheet and the first Mac version |
| [Release Notes (v3.2.0)](docs/ReleaseNotes_3.2.0.md) | Version 3.2.0: the web page previews switch |
| [Release Notes (v3.3.0)](docs/ReleaseNotes_3.3.0.md) | Version 3.3.0: Ask Before Switching Models, GPT-6.3 Astra and two Pro extras |

---

## Roadmap

The completed 2.6 source includes current-model native orchestration, Workbench, voice recovery, hosted MCP discovery, browser/search hardening, full job exports and persistence fixes. Versions 2.6 through 3.3 have shipped on iPhone and iPad, and the Mac app has shipped with them since 3.1. Remaining work includes broader physical voice/accessibility/device checks, private MCP OAuth coverage and account-dependent service validation. See the [current roadmap](ROADMAP.md); planned work and its status are kept in the project's Notion roadmap.

---

## License

OpenResponses is released under the [MIT License](LICENSE).
