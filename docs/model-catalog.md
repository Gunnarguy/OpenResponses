# Model list

Added in 2.8 (2026-09-29), after GPT-6.1 Sol came out and the model menus could not list it without an app update.
Nothing has to be done by hand when OpenAI releases a model: the account's model list shows it, and the app reads its
settings from OpenAI's docs site.

| Source | What it gives | When |
|---|---|---|
| `OpenResponses/Resources/ModelCatalog/ModelCatalog.json`, built in | The models the app knows, in menu order, with their reasoning efforts, pro mode, async tool calls and summaries; the default model; retired models and where their presets move | Always |
| GET /models with the user's key | Which models the account can use, and each one's `shutdown_date` | Once per launch (`ChatViewModel.refreshAccountModels`) |
| The model's page on OpenAI's docs site, `https://developers.openai.com/api/docs/models/<id>.md` | Reasoning efforts, a summary, and whether the Responses API supports it, for a model the built-in list does not name | The first time the account lists the model, again after 7 days, at most 3 pages per launch |

A new general-purpose model that the built-in list does not name yet (since 3.3 the list has `gpt-6.3-astra`, so a later one such as a `gpt-6.4` release) appears at the top of the chat status bar menu and the request
settings menu at the next launch after the account lists it. Until its page has been read, its reasoning options start
at low (GPT-6 Astra and GPT-6.1 Sol reject `none` with HTTP 400), pro mode is on only up to GPT-6.2, and async tool
calls are on for versions after 6.0. A page that says the Responses API does not support the model takes it out of the menus. A page
that cannot be read leaves those fallbacks in place until the next try.

Pro mode stopped being assumed for later releases in 3.3. GPT-6.3 Astra (released 2026-12-11) has no pro mode
("GPT-6.3 Astra doesn't support Pro mode or Ultrafast mode", developers.openai.com/api/docs/guides/latest-model, read
2026-12-19), and before 3.3 the app had no entry for it, so a preset in pro mode sent `reasoning.mode: "pro"` to it.
A parameter left out costs a feature; one the model lacks fails the request. A release after 6.2 therefore gets pro
mode only from a built-in entry (`CurrentModelCatalog.proByVersion`). The GPT-6.3 Astra page also words its efforts
differently ("For a fixed reasoning effort, choose `low`, ..."), and the parser reads both forms.

A model whose GET /models entry has a `shutdown_date` within 30 days, or past, counts as retired: it leaves the model
lists, and a preset naming it moves to its replacement.

From 3.3, Settings → Model & Reasoning → Ask Before Switching Models (off by default) stops that move: the preset keeps
its model, and the next send waits for the user to keep it, switch or cancel (`ChatViewModel+ModelLock.swift`). Keep
Using is offered only while the account's last GET /models list still has the model and any `shutdown_date` is ahead,
and only when `ModelCompatibilityService` knows the model's settings; `getCapabilities` then answers for the kept model
as it did before retirement.

The docs request carries no personal data, chat content or API key, and Explore Demo and unit tests make none. The
privacy policy at https://gunndamental.com/openresponses/privacy/ describes both automatic requests (section 3, updated
2026-09-29). Page text is parsed as data for settings the app already has, never run (App Review Guideline 2.5.2).

## The built-in file

```json
{
  "schema": 1,
  "revision": 3,
  "updated": "2026-12-19",
  "notes": "free text",
  "defaultModel": "gpt-6.2-sol",
  "current": [
    {"id": "gpt-6.1-sol", "summary": "Near-Astra performance at a lower cost", "reasoningEfforts": ["low", "medium", "high", "xhigh", "max"], "pro": true, "asyncTools": true, "released": "2026-09-29"}
  ],
  "earlier": ["gpt-5.5", "gpt-4o"],
  "successors": {"gpt-4o": "gpt-6-luna"},
  "retired": [{"id": "gpt-5-mini", "replacement": "gpt-6.1-terra"}, {"id": "gpt-5-pro", "replacement": "gpt-6.1-sol", "pro": true}, {"id": "o1-pro"}]
}
```

| Field | Meaning |
|---|---|
| `schema` | Must be 1. |
| `revision`, `updated` | Raise and date them with every change. |
| `defaultModel` | Default for new presets, the API Workbench and onboarding. Existing presets keep their model (Notion Decision row). |
| `current` | Menu order, top first. `summary` is the line under the name (1 to 80 characters). `reasoningEfforts` lists the values the model page gives, lowest first, from none, minimal, low, medium, high, xhigh, max. `pro` is `reasoning.mode: "pro"` (false for `gpt-6.3-astra`); `asyncTools` is `async: true` on function and custom tools. |
| `earlier` | Older models listed after the current ones. Their reasoning options come from rules in `CurrentModelCatalog`. |
| `successors` | Optional. For an `earlier` model whose shutdown OpenAI has announced: where its presets move once the account's GET /models gives a `shutdown_date` within 30 days (the longest matching key wins, so dated snapshots follow it). Added in 3.1 (revision 2). |
| `retired` | Hidden from every model list. A preset naming one, or a dated snapshot of one, moves to `replacement` (the longest matching entry wins), then to the `successors` entry, then to `defaultModel`. `"pro": true` also switches the preset to `reasoning.mode: "pro"`, as the deprecations page names for gpt-5-pro and o3-pro. |

Model IDs are lowercase letters, digits, dots and hyphens, and each appears once across `current`, `earlier` and
`retired`. `ModelCatalog.problem()` enforces these rules, and the unit tests fail if the built-in file breaks them.

## Upkeep

Nothing is needed for a new model. Edit the built-in file in an app release to change the default model, the order,
a summary, or a setting the docs page cannot give (pro mode and async tool calls are not on model pages), or to retire
a model before its shutdown date is within 30 days.

If OpenAI changes the layout of its model pages, `ModelCatalog.settings(fromDocsPage:id:checkedOn:)` stops finding
settings and new models keep the fallbacks. `testTheLiveGPT61SolPageStillGivesItsSettings` checks the live page:

```bash
TEST_RUNNER_LIVE_OPENAI_DOCS=1 xcodebuild test -project OpenResponses.xcodeproj -scheme OpenResponses -destination "platform=iOS Simulator,name=OpenResponses tests" -only-testing:OpenResponsesTests/ModelCatalogTests -derivedDataPath "$TMPDIR/openresponses-derived" CODE_SIGNING_ALLOWED=NO
```
