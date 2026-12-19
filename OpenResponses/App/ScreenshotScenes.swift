//
//  ScreenshotScenes.swift
//  OpenResponses
//
//  The canned data behind the App Store screenshot scenes (ScreenshotMode.swift), DEBUG builds only. The app's own
//  views draw every scene from it; nothing here draws anything. Model names come from the built-in catalog, never
//  from a literal, except gpt-4o in the model lock scene, which the catalog lists under `earlier`.
//
//  Where the numbers and facts come from:
//  - Model lock: gpt-4o with shutdown_date 2027-01-14 and replacement gpt-6-luna (OpenAI's deprecations page, as
//    recorded in docs/research/openai-api-gaps-2026-11.md; the catalog's `successors`). The alert's words are built by
//    ChatViewModel.holdSendForModelSwitchIfNeeded, not written here. A date within 30 days is what makes the app treat
//    the model as retiring, so this scene reads differently once that date has passed.
//  - Web search: the eclipse dates are NASA's and timeanddate.com's; the links are those pages.
//  - Decisions: the app's built-in example request with the answers from OpenAI's Decisions API reference example,
//    the same values DecisionsView's preview uses.
//  - Workbench: the events a streamed POST /v1/responses sends for the Workbench's own "Basic response" example.
//

#if DEBUG
import Foundation

enum ScreenshotScenes {
    // MARK: - Chat scenes

    static func stage(_ scene: ScreenshotMode.Scene, on viewModel: ChatViewModel) {
        switch scene {
        case .modelLock:
            var prompt = Prompt.defaultPrompt()
            prompt.openAIModel = retiringModel
            viewModel.activePrompt = prompt
            show(lockChat, title: "Trail club names", on: viewModel)
            viewModel.composerDraft = lockDraft
        case .webSearch, .requestInspector, .modelPicker:
            show(webSearchChat, title: "Next total solar eclipse", responseID: "resp_0b7e41c2a9d85f3e6c1047ab92de5f38", on: viewModel)
        case .python:
            viewModel.activePrompt.currentOptions.localPython = true
            let answer = ChatMessage(role: .assistant, text: nil, toolsUsed: ["function"], toolTimeline: [
                ToolExecutionTimeline(toolType: "function_call", toolName: "run_python", status: .running,
                                      rawArguments: ResponsesAPIClient.pretty(["code": pythonCode]))
            ])
            show([ChatMessage(role: .user, text: "What weekday is July 4, 2076, and how many days away is it? Check it with code."), answer],
                 title: "July 4, 2076", on: viewModel)
            // The answer is still open while the app waits for Run or Don't Run.
            viewModel.streamingMessageId = answer.id
            viewModel.isStreaming = true
        case .connectors:
            viewModel.activePrompt.enableMCPTool = true
            viewModel.activePrompt.currentOptions.mcpConnectionIDs = connections.filter { $0.name != "Linear" }.map(\.id)
        case .decisions, .workbench:
            // On iPad, Settings is a sheet over the chat; the chat behind it is the web search one, not an empty one.
            show(webSearchChat, title: "Next total solar eclipse", responseID: "resp_0b7e41c2a9d85f3e6c1047ab92de5f38", on: viewModel)
        }
    }

    private static func show(_ messages: [ChatMessage], title: String, responseID: String? = nil, on viewModel: ChatViewModel) {
        guard var conversation = viewModel.activeConversation else { return }
        conversation.title = title
        conversation.messages = messages
        conversation.lastResponseId = responseID
        if let index = viewModel.conversations.firstIndex(where: { $0.id == conversation.id }) {
            viewModel.conversations[index] = conversation
        }
        viewModel.activeConversation = conversation
        viewModel.lastTokenUsage = messages.last { $0.role == .assistant }?.tokenUsage
    }

    // MARK: Model lock

    static let retiringModel = "gpt-4o"
    static let shutdowns = [retiringModel: "2027-01-14"]
    /// The account's GET /models list as the lock reads it: the catalog's models, the retiring one among them.
    static var listedModels: [String] { CurrentModelCatalog.recommended + CurrentModelCatalog.legacy }
    static let lockDraft = "Which one fits best on a trail sign?"

    private static var lockChat: [ChatMessage] { [
        ChatMessage(role: .user, text: "Give me three names for a weekend hiking club."),
        ChatMessage(role: .assistant, text: """
        Here are three:

        1. **Switchback Society**
        2. **The Saturday Summit Club**
        3. **Trailhead Regulars**
        """, tokenUsage: TokenUsage(input: 31, output: 27, total: 58, model: "gpt-4o-2024-08-06")),
    ] }

    // MARK: Web search

    private static var webSearchChat: [ChatMessage] { [
        ChatMessage(role: .user, text: "When is the next total solar eclipse I can see from the US?"),
        ChatMessage(role: .assistant, text: """
        The next total solar eclipse visible from the contiguous United States is on **August 23, 2044**. Totality crosses Montana and North Dakota near sunset. ([science.nasa.gov](https://science.nasa.gov/eclipses/future-eclipses/))

        A longer one follows on **August 12, 2045**, with a path of totality from California to Florida. ([timeanddate.com](https://www.timeanddate.com/eclipse/solar/2045-august-12))

        Alaska sees totality sooner, on March 30, 2033. ([timeanddate.com](https://www.timeanddate.com/eclipse/solar/2033-march-30))
        """,
        toolsUsed: ["web_search"],
        tokenUsage: TokenUsage(input: 9_486, output: 214, total: 9_700, model: CurrentModelCatalog.defaultModel),
        toolTimeline: [
            ToolExecutionTimeline(toolType: "web_search_call", toolName: "web_search_call", status: .completed),
            ToolExecutionTimeline(toolType: "web_search_call", toolName: "web_search_call", status: .completed),
        ]),
    ] }

    // MARK: Local Python

    static let pythonCode = """
    from datetime import date

    target = date(2076, 7, 4)
    today = date.today()

    print(target.strftime("%A, %B %d, %Y"))
    print((target - today).days, "days from today")
    """

    // MARK: - Model picker

    /// The catalog's models as GET /models returns them, in the order DynamicModelSelector sorts them.
    static var pickerModels: [OpenAIModel] {
        (CurrentModelCatalog.recommended + CurrentModelCatalog.legacy)
            .filter { !CurrentModelCatalog.isRetired($0) && ModelCompatibilityService.shared.getCapabilities(for: $0) != nil }
            .map { OpenAIModel(id: $0, object: "model", created: 0, ownedBy: "openai") }
    }

    // MARK: - Connectors

    /// Two signed-in accounts and one server connected with a token, from the app's featured list.
    static let connections: [MCPConnection] = [
        connection("0F0E1A52-6D4B-4C1E-9A60-51C0A1D2E301", provider: "notion", authentication: .oauth),
        connection("0F0E1A52-6D4B-4C1E-9A60-51C0A1D2E302", provider: "github", authentication: .apiKey),
        connection("0F0E1A52-6D4B-4C1E-9A60-51C0A1D2E303", provider: "linear", authentication: .oauth),
    ].compactMap { $0 }

    private static func connection(_ id: String, provider: String, authentication: MCPConnection.Authentication) -> MCPConnection? {
        guard let id = UUID(uuidString: id), let featured = MCPProvider.featured.first(where: { $0.id == provider }) else { return nil }
        // A token connection is saved under "custom", as MCPConnectionStore.addAPIKey saves it.
        return MCPConnection(id: id, providerID: authentication == .apiKey ? "custom" : featured.id, name: featured.name,
                             serverURL: featured.serverURL, authentication: authentication)
    }

    /// The store's archive (version 1, one record per connection) with no credentials in it.
    static var connectionArchive: Data? {
        let records = connections.compactMap { connection -> [String: Any]? in
            guard let data = try? JSONEncoder().encode(connection), let object = try? JSONSerialization.jsonObject(with: data) else { return nil }
            return ["connection": object]
        }
        return try? JSONSerialization.data(withJSONObject: ["version": 1, "records": records])
    }

    // MARK: - Decisions

    static var decisionsResult: DecisionsResult {
        DecisionsResult(json: [
            "model": CurrentModelCatalog.decisionsModel,
            "answers": [
                ["type": "choice", "name": "department", "choice": "billing", "confidence": 0.93,
                 "probabilities": [["value": "billing", "probability": 0.95], ["value": "technical", "probability": 0.02],
                                   ["value": "shipping", "probability": 0.01], ["value": "other", "probability": 0.02]]],
                ["type": "predicate", "name": "asks_for_refund", "probability": 0.92],
                ["type": "score", "name": "urgency", "score": 1.1, "confidence": 0.55,
                 "probabilities": [["value": 0, "label": "Low", "probability": 0.1], ["value": 1, "label": "Medium", "probability": 0.7],
                                   ["value": 2, "label": "High", "probability": 0.2]]],
            ],
            "usage": ["input_tokens": 42, "input_tokens_details": ["cached_tokens": 0]],
        ])
    }

    // MARK: - API Workbench

    /// A streamed answer to the Workbench's "Basic response" example, event by event.
    static var workbenchEvents: [[String: Any]] {
        let model = CurrentModelCatalog.defaultModel
        let responseID = "resp_0c52d8e1f7a34b96a0d3c5e2718f4b6a"
        let itemID = "msg_0c52d8e1f7a34b96b1e4d6f3829a5c7b"
        let deltas = ["The Responses API takes", " your input and returns", " the model's output in one request,",
                      " with tools and reasoning", " as options.", " This request asks for a short text answer",
                      " and caps it at 2,048 output tokens."]
        let text = deltas.joined()
        func response(status: String, output: [[String: Any]], usage: Any) -> [String: Any] {
            ["id": responseID, "object": "response", "created_at": 1_797_672_060, "status": status, "background": false,
             "error": NSNull(), "incomplete_details": NSNull(), "instructions": NSNull(), "max_output_tokens": 2048,
             "model": model, "output": output, "parallel_tool_calls": true, "previous_response_id": NSNull(),
             "reasoning": ["effort": "low", "summary": NSNull()], "service_tier": "auto", "store": false,
             "text": ["format": ["type": "text"], "verbosity": "medium"], "tool_choice": "auto", "tools": [[String: Any]](),
             "truncation": "disabled", "usage": usage, "metadata": [String: Any]()]
        }
        let part: [String: Any] = ["type": "output_text", "text": text, "annotations": [[String: Any]]()]
        let item: [String: Any] = ["id": itemID, "type": "message", "status": "completed", "role": "assistant", "content": [part]]
        let usage: [String: Any] = ["input_tokens": 17, "input_tokens_details": ["cached_tokens": 0], "output_tokens": 36,
                                    "output_tokens_details": ["reasoning_tokens": 0], "total_tokens": 53]
        var events: [[String: Any]] = [
            ["type": "response.created", "response": response(status: "in_progress", output: [], usage: NSNull())],
            ["type": "response.in_progress", "response": response(status: "in_progress", output: [], usage: NSNull())],
            ["type": "response.output_item.added", "output_index": 0,
             "item": ["id": itemID, "type": "message", "status": "in_progress", "role": "assistant", "content": [[String: Any]]()]],
            ["type": "response.content_part.added", "item_id": itemID, "output_index": 0, "content_index": 0,
             "part": ["type": "output_text", "text": "", "annotations": [[String: Any]]()]],
        ]
        events += deltas.map { delta -> [String: Any] in
            ["type": "response.output_text.delta", "item_id": itemID, "output_index": 0, "content_index": 0, "delta": delta]
        }
        events += [
            ["type": "response.output_text.done", "item_id": itemID, "output_index": 0, "content_index": 0, "text": text],
            ["type": "response.content_part.done", "item_id": itemID, "output_index": 0, "content_index": 0, "part": part],
            ["type": "response.output_item.done", "output_index": 0, "item": item],
            ["type": "response.completed", "response": response(status: "completed", output: [item], usage: usage)],
        ]
        return events.enumerated().map { index, event -> [String: Any] in
            var numbered = event
            numbered["sequence_number"] = index
            return numbered
        }
    }
}
#endif
