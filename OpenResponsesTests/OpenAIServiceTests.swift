//
//  OpenAIServiceTests.swift
//  OpenResponsesTests
//

@testable import OpenResponses
import XCTest
import UIKit
import SwiftUI
import StoreKit
import StoreKitTest

final class OpenAIServiceTests: XCTestCase {
    private var service: OpenAIService!

    override func setUp() {
        super.setUp()
        service = OpenAIService()
    }

    override func tearDown() {
        service = nil
        super.tearDown()
    }

    private func buildRequest(
        prompt: Prompt,
        message: String = "Hello",
        stream: Bool = false,
        previousResponseID: String? = nil,
        conversationID: String? = nil
    ) -> [String: Any] {
        service.testing_buildRequestObject(
            for: prompt,
            userMessage: message,
            previousResponseId: previousResponseID,
            conversationId: conversationID,
            stream: stream
        )
    }

    private func buildFunctionOutputsRequest(
        prompt: Prompt = .defaultPrompt(),
        model: String = "gpt-4o",
        previousResponseID: String? = nil,
        conversationID: String? = nil
    ) throws -> [String: Any] {
        try service.testing_buildFunctionOutputsRequestObject(
            outputs: [
                FunctionCallOutputPayload(
                    callId: "call_123",
                    output: #"{"status":"ok"}"#,
                    functionName: "fetchAppleReminders",
                    callItem: nil
                )
            ],
            model: model,
            previousResponseId: previousResponseID,
            conversationId: conversationID,
            prompt: prompt
        )
    }

    private func buildComputerCallOutputRequest(
        model: String,
        currentURL: String? = "https://example.com/path"
    ) throws -> [String: Any] {
        try service.testing_buildComputerCallOutputRequestObject(
            callId: "call_123",
            output: [
                "type": "computer_screenshot",
                "image_url": "data:image/png;base64,abcd",
            ],
            model: model,
            previousResponseId: "resp_123",
            acknowledgedSafetyChecks: nil,
            currentUrl: currentURL
        )
    }

    func testRequestIncludesModelAndStreamFlag() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-4o"

        let request = buildRequest(prompt: prompt, message: "Hi", stream: true)

        XCTAssertEqual(request["model"] as? String, "gpt-4o")
        XCTAssertEqual(request["stream"] as? Bool, true)

        let input = request["input"] as? [[String: Any]]
        XCTAssertEqual(input?.count, 1)
        let userMessage = input?.first
        XCTAssertEqual(userMessage?["role"] as? String, "user")

        if let content = userMessage?["content"] as? [[String: Any]] {
            XCTAssertEqual(content.first?["type"] as? String, "input_text")
            XCTAssertEqual(content.first?["text"] as? String, "Hi")
        } else {
            XCTFail("User content should use structured array")
        }
    }

    func testRequestAddsStableAutomaticPromptCacheKey() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"

        let first = buildRequest(prompt: prompt)
        let second = buildRequest(prompt: prompt)

        let expected = "openresponses:prompt:\(prompt.id.uuidString.lowercased())"
        XCTAssertEqual(first["prompt_cache_key"] as? String, expected)
        XCTAssertEqual(second["prompt_cache_key"] as? String, expected)
    }

    func testExplicitPromptCacheKeyOverridesAutomaticKey() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"
        prompt.promptCacheKey = "tenant:acme:assistant-v2"

        let request = buildRequest(prompt: prompt)

        XCTAssertEqual(
            request["prompt_cache_key"] as? String,
            "tenant:acme:assistant-v2"
        )
    }

    @MainActor
    func testLegacyNumericPromptCacheTTLNormalizesToCurrentValue() throws {
        let data = Data(#"{"mode":"implicit","ttl":30}"#.utf8)
        let options = try JSONDecoder().decode(PromptCacheOptions.self, from: data)

        XCTAssertEqual(options.mode, "implicit")
        XCTAssertEqual(options.ttl, "30m")
    }

    func testModelAliasNormalizationForAPI() {
        var prompt = Prompt.defaultPrompt()

        prompt.openAIModel = "gpt-5.5-thinking"
        XCTAssertEqual(buildRequest(prompt: prompt)["model"] as? String, "gpt-5.5")

        prompt.openAIModel = "gpt-5.4-thinking-mini"
        XCTAssertEqual(buildRequest(prompt: prompt)["model"] as? String, "gpt-5.4-mini")
    }

    func testModelAliasNormalizationAlsoDrivesCapabilityChecks() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4-thinking"
        prompt.reasoningEffort = "none"
        prompt.temperature = 0.42
        prompt.enableComputerUse = true
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Use the computer", stream: true)

        XCTAssertEqual(request["model"] as? String, "gpt-5.4")
        XCTAssertEqual(request["temperature"] as? Double, 0.42)

        guard let tools = request["tools"] as? [[String: Any]] else {
            return XCTFail("Expected tools for normalized alias")
        }
        XCTAssertTrue(tools.contains { $0["type"] as? String == "computer" })
    }

    func testDatedSnapshotModelUsesBaseFamilyCapabilitiesWithoutChangingModelId() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4-mini-2026-05-28"
        prompt.enableComputerUse = true
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Use the computer", stream: true)

        XCTAssertEqual(request["model"] as? String, "gpt-5.4-mini-2026-05-28")
        let tools = (request["tools"] as? [[String: Any]]) ?? []
        XCTAssertTrue(tools.contains { $0["type"] as? String == "computer" })
    }

    func testProAliasNormalizesButKeepsComputerDisabled() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4-thinking-pro"
        prompt.enableComputerUse = true
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Use the computer", stream: true)

        XCTAssertEqual(request["model"] as? String, "gpt-5.4-pro")
        let tools = (request["tools"] as? [[String: Any]]) ?? []
        XCTAssertFalse(tools.contains { $0["type"] as? String == "computer" })
    }

    func testDeveloperInstructionsAppearBeforeUserMessage() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-6.1-sol" // GPT-6.2 puts the system instructions first (OpenAIAPIGapTests)
        prompt.developerInstructions = "Be concise."

        let request = buildRequest(prompt: prompt, message: "Summarize this")

        guard let input = request["input"] as? [[String: Any]] else {
            return XCTFail("Input array missing")
        }

        XCTAssertEqual(input.first?["role"] as? String, "developer")
        XCTAssertEqual(input.first?["content"] as? String, "Be concise.")
        XCTAssertEqual(input.last?["role"] as? String, "user")
    }

    func testTemperatureIncludedWhenSupported() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-4o"
        prompt.temperature = 0.42

        let request = buildRequest(prompt: prompt)

        XCTAssertEqual(request["temperature"] as? Double, 0.42)
    }

    func testGPT54OmitsSamplingParametersWhenReasoningIsEnabled() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"
        prompt.reasoningEffort = "medium"
        prompt.temperature = 0.42
        prompt.topP = 0.25

        let request = buildRequest(prompt: prompt)

        XCTAssertNil(request["temperature"])
        XCTAssertNil(request["top_p"])
    }

    func testGPT54IncludesSamplingParametersWhenReasoningIsNone() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"
        prompt.reasoningEffort = "none"
        prompt.temperature = 0.42
        prompt.topP = 0.25

        let request = buildRequest(prompt: prompt)

        XCTAssertEqual(request["temperature"] as? Double, 0.42)
        XCTAssertEqual(request["top_p"] as? Double, 0.25)
    }

    func testGPT55OmitsSamplingParametersWhenReasoningIsEnabled() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.5"
        prompt.reasoningEffort = "high"
        prompt.temperature = 0.42
        prompt.topP = 0.25

        let request = buildRequest(prompt: prompt)

        XCTAssertNil(request["temperature"])
        XCTAssertNil(request["top_p"])
    }

    func testGPT55IncludesSamplingParametersWhenReasoningIsNone() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.5"
        prompt.reasoningEffort = "none"
        prompt.temperature = 0.42
        prompt.topP = 0.25

        let request = buildRequest(prompt: prompt)

        XCTAssertEqual(request["temperature"] as? Double, 0.42)
        XCTAssertEqual(request["top_p"] as? Double, 0.25)
    }

    func testMaxOutputTokensIncluded() {
        var prompt = Prompt.defaultPrompt()
        prompt.maxOutputTokens = 1500

        let request = buildRequest(prompt: prompt)

        XCTAssertEqual(request["max_output_tokens"] as? Int, 1500)
    }

    func testReasoningPayloadForReasoningModel() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4-mini"
        prompt.reasoningEffort = "high"
        prompt.reasoningSummary = "concise"

        let request = buildRequest(prompt: prompt)

        let reasoning = request["reasoning"] as? [String: Any]
        XCTAssertEqual(reasoning?["effort"] as? String, "high")
        XCTAssertEqual(reasoning?["summary"] as? String, "concise")
    }

    func testAppleInstructionsExplainLocalTimeAndReminderCompletionDefault() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-6.1-sol" // top-level instructions; GPT-6.2 sends them as a developer message
        prompt.enableAppleIntegrations = true

        let request = buildRequest(prompt: prompt)
        let instructions = request["instructions"] as? String

        XCTAssertTrue(instructions?.contains("device's local time zone") == true)
        XCTAssertTrue(instructions?.contains("omit the `completed` filter") == true)
    }

    func testToolsIncludeCodeInterpreterWhenEnabled() {
        var prompt = Prompt.defaultPrompt()
        prompt.enableCodeInterpreter = true
        prompt.enableImageGeneration = false
        prompt.enableWebSearch = false
        prompt.enableFileSearch = false

        let request = buildRequest(prompt: prompt, message: "Calculate area")

        guard let tools = request["tools"] as? [[String: Any]] else {
            return XCTFail("Expected tools payload")
        }

        XCTAssertTrue(tools.contains { $0["type"] as? String == "code_interpreter" })
    }

    func testCodeInterpreterPreloadFileIdsAreNestedUnderContainer() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-4o"
        prompt.enableCodeInterpreter = true
        prompt.codeInterpreterPreloadFileIds = "file_a, file_b"
        prompt.enableImageGeneration = false
        prompt.enableWebSearch = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Analyze files")

        guard let tools = request["tools"] as? [[String: Any]],
              let codeInterpreter = tools.first(where: { $0["type"] as? String == "code_interpreter" }),
              let container = codeInterpreter["container"] as? [String: Any]
        else {
            return XCTFail("Expected code_interpreter tool with nested container")
        }

        XCTAssertEqual(container["type"] as? String, "auto")
        XCTAssertEqual(container["file_ids"] as? [String], ["file_a", "file_b"])
        XCTAssertNil(codeInterpreter["file_ids"])
    }

    func testGPT54ComputerToolUsesGAShape() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"
        prompt.enableComputerUse = true
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Use the computer", stream: true)

        guard let tools = request["tools"] as? [[String: Any]],
              let computerTool = tools.first(where: { $0["type"] as? String == "computer" })
        else {
            return XCTFail("Expected GA computer tool payload")
        }

        XCTAssertNil(computerTool["display_width"])
        XCTAssertNil(computerTool["display_height"])
        XCTAssertNil(computerTool["environment"])
    }

    func testComputerUseAlsoAddsLiveBrowserFunctionTools() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"
        prompt.enableComputerUse = true
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Use the browser", stream: true)

        guard let tools = request["tools"] as? [[String: Any]] else {
            return XCTFail("Expected tools payload")
        }

        let functionNames = Set(
            tools
                .filter { $0["type"] as? String == "function" }
                .compactMap { $0["name"] as? String }
        )

        XCTAssertTrue(functionNames.contains("browserNavigate"))
        XCTAssertTrue(functionNames.contains("browserRead"))
        XCTAssertTrue(functionNames.contains("browserSearch"))
        XCTAssertTrue(functionNames.contains("browserClick"))
        XCTAssertTrue(functionNames.contains("browserType"))
        XCTAssertTrue(functionNames.contains("browserScroll"))

        let instructions = request["instructions"] as? String
        XCTAssertTrue(instructions?.contains("Prefer the live browser function tools") == true)
    }

    func testUltraStrictComputerUseSkipsLiveBrowserFunctionTools() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-5.4"
        prompt.enableComputerUse = true
        prompt.ultraStrictComputerUse = true
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false

        let request = buildRequest(prompt: prompt, message: "Use the browser", stream: true)

        let tools = (request["tools"] as? [[String: Any]]) ?? []
        let functionNames = Set(
            tools
                .filter { $0["type"] as? String == "function" }
                .compactMap { $0["name"] as? String }
        )

        XCTAssertFalse(functionNames.contains("browserNavigate"))
        XCTAssertFalse(functionNames.contains("browserRead"))
        XCTAssertTrue(tools.contains { $0["type"] as? String == "computer" })
    }


    func testGPT54ComputerCallOutputOmitsCurrentURLAndUsesOriginalDetail() throws {
        let request = try buildComputerCallOutputRequest(model: "gpt-5.4")

        guard let input = request["input"] as? [[String: Any]],
              let computerOutput = input.first,
              let output = computerOutput["output"] as? [String: Any] else {
            return XCTFail("Expected computer_call_output request payload")
        }

        XCTAssertEqual(computerOutput["type"] as? String, "computer_call_output")
        XCTAssertEqual(computerOutput["call_id"] as? String, "call_123")
        XCTAssertNil(computerOutput["current_url"])
        XCTAssertEqual(output["type"] as? String, "computer_screenshot")
        XCTAssertEqual(output["detail"] as? String, "original")
        XCTAssertNil(request["truncation"])

        guard let tools = request["tools"] as? [[String: Any]] else {
            return XCTFail("Expected tools payload")
        }
        XCTAssertEqual(tools.first?["type"] as? String, "computer")
    }

    func testComputerCallOutputNormalizesModelAlias() throws {
        let request = try buildComputerCallOutputRequest(model: "gpt-5.4-thinking")

        XCTAssertEqual(request["model"] as? String, "gpt-5.4")

        guard let tools = request["tools"] as? [[String: Any]] else {
            return XCTFail("Expected tools payload")
        }
        XCTAssertEqual(tools.first?["type"] as? String, "computer")
    }


    func testMCPConnectorToolNotIncludedWhenAuthorizationMissing() {
        // Regression test: OpenAI requires `authorization` whenever `connector_id` is specified.
        // If missing, the whole request fails with HTTP 400.
        let connectorId = "connector_dropbox"
        let authKey = "mcp_connector_\(connectorId)"
        _ = KeychainService.shared.delete(forKey: authKey)

        var prompt = Prompt.defaultPrompt()
        prompt.enableMCPTool = true
        prompt.mcpIsConnector = true
        prompt.mcpConnectorId = connectorId
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableWebSearch = false
        prompt.enableCodeInterpreter = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false

        let request = buildRequest(prompt: prompt, message: "Use MCP tools")

        // If the connector tool is skipped and there are no other enabled tools, the request may omit
        // the `tools` field entirely. Treat missing tools as an empty list.
        let tools = (request["tools"] as? [[String: Any]]) ?? []

        let hasDropboxConnector = tools.contains { tool in
            tool["type"] as? String == "mcp" && (tool["connector_id"] as? String == connectorId)
        }
        XCTAssertFalse(hasDropboxConnector)
    }

    func testMCPConnectorToolIncludedWithAuthorization() {
        let connectorId = "connector_dropbox"
        let authKey = "mcp_connector_\(connectorId)"
        XCTAssertTrue(KeychainService.shared.save(value: "test-oauth-token", forKey: authKey))

        var prompt = Prompt.defaultPrompt()
        prompt.enableMCPTool = true
        prompt.mcpIsConnector = true
        prompt.mcpConnectorId = connectorId
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableWebSearch = false
        prompt.enableCodeInterpreter = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false

        let request = buildRequest(prompt: prompt, message: "Use MCP tools")

        let tools = (request["tools"] as? [[String: Any]]) ?? []
        XCTAssertTrue(tools.contains { tool in
            tool["type"] as? String == "mcp" && (tool["connector_id"] as? String == connectorId)
        })
    }

    func testRemoteMCPToolIncludedForPublicServer() {
        let label = "deepwiki"
        _ = KeychainService.shared.delete(forKey: "mcp_manual_\(label)")

        var prompt = Prompt.defaultPrompt()
        prompt.enableMCPTool = true
        prompt.mcpIsConnector = false
        prompt.mcpServerLabel = label
        prompt.mcpServerURL = "https://mcp.deepwiki.com/mcp"
        prompt.mcpRequireApproval = "never"
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableWebSearch = false
        prompt.enableCodeInterpreter = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false

        let request = buildRequest(prompt: prompt, message: "Use MCP tools")

        let tools = (request["tools"] as? [[String: Any]]) ?? []
        XCTAssertTrue(tools.contains { tool in
            tool["type"] as? String == "mcp" && (tool["server_url"] as? String) == "https://mcp.deepwiki.com/mcp"
        })
    }

    func testRemoteMCPToolIncludedWithAuthorization() {
        let label = "github"
        _ = KeychainService.shared.delete(forKey: "mcp_manual_\(label)")

        var prompt = Prompt.defaultPrompt()
        prompt.enableMCPTool = true
        prompt.mcpIsConnector = false
        prompt.mcpServerLabel = label
        prompt.mcpServerURL = "https://api.githubcopilot.com/mcp/"
        prompt.mcpRequireApproval = "always"
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableWebSearch = false
        prompt.enableCodeInterpreter = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false
        prompt.secureMCPHeaders = ["Authorization": "Bearer github-oauth-token"]

        let request = buildRequest(prompt: prompt, message: "Use MCP tools")

        let tools = (request["tools"] as? [[String: Any]]) ?? []
        XCTAssertTrue(tools.contains { tool in
            tool["type"] as? String == "mcp" && (tool["server_url"] as? String) == "https://api.githubcopilot.com/mcp/"
        })
    }

    func testFileSearchToolCarriesVectorStoreIds() {
        var prompt = Prompt.defaultPrompt()
        prompt.enableFileSearch = true
        prompt.selectedVectorStoreIds = "vs_123, vs_456"
        prompt.enableCodeInterpreter = false
        prompt.enableWebSearch = false
        prompt.enableImageGeneration = false

        let request = buildRequest(prompt: prompt, message: "Search my docs")

        guard let tools = request["tools"] as? [[String: Any]],
              let fileSearch = tools.first(where: { $0["type"] as? String == "file_search" }),
              let ids = fileSearch["vector_store_ids"] as? [String]
        else {
            return XCTFail("Expected file_search tool with vector store IDs")
        }

        XCTAssertEqual(ids, ["vs_123", "vs_456"])
    }

    func testWebSearchToolIncludedWhenEnabled() {
        var prompt = Prompt.defaultPrompt()
        prompt.enableWebSearch = true
        prompt.webSearchMode = "grounded"
        prompt.enableCodeInterpreter = false
        prompt.enableImageGeneration = false
        prompt.enableFileSearch = false

        let request = buildRequest(prompt: prompt, message: "Latest news")

        guard let tools = request["tools"] as? [[String: Any]] else {
            return XCTFail("Expected tools payload")
        }

        XCTAssertTrue(tools.contains { $0["type"] as? String == "web_search" })
        XCTAssertFalse(tools.contains { $0["profile"] != nil }, "The live API rejects the legacy profile parameter")
    }

    func testMetadataParsedIntoDictionary() {
        var prompt = Prompt.defaultPrompt()
        prompt.metadata = "{\"user_id\":\"test123\",\"session\":\"abc\"}"

        let request = buildRequest(prompt: prompt)

        let metadata = request["metadata"] as? [String: Any]
        XCTAssertEqual(metadata?["user_id"] as? String, "test123")
        XCTAssertEqual(metadata?["session"] as? String, "abc")
    }

    func testInvalidMetadataSilentlyIgnored() {
        var prompt = Prompt.defaultPrompt()
        prompt.metadata = "not json"

        let request = buildRequest(prompt: prompt)

        XCTAssertNil(request["metadata"])
    }

    func testPreviousResponseIdPropagates() {
        let request = buildRequest(prompt: Prompt.defaultPrompt(), previousResponseID: "resp_123")
        XCTAssertEqual(request["previous_response_id"] as? String, "resp_123")
    }

    func testConversationIdPropagates() {
        let request = buildRequest(prompt: Prompt.defaultPrompt(), conversationID: "conv_789")
        XCTAssertEqual(request["conversation"] as? String, "conv_789")
        XCTAssertNil(request["conversation_id"])
    }

    func testPreviousResponseIdWinsOverConversationId() {
        let request = buildRequest(
            prompt: Prompt.defaultPrompt(),
            previousResponseID: "resp_123",
            conversationID: "conv_789"
        )

        XCTAssertEqual(request["previous_response_id"] as? String, "resp_123")
        XCTAssertNil(request["conversation"])
    }

    func testFunctionOutputsRequestOmitsConversationWhenPreviousResponseIdIsPresent() throws {
        let request = try buildFunctionOutputsRequest(
            previousResponseID: "resp_123",
            conversationID: "conv_789"
        )

        XCTAssertEqual(request["previous_response_id"] as? String, "resp_123")
        XCTAssertNil(request["conversation"])
    }

    func testFunctionOutputsRequestIncludesConversationWhenPreviousResponseIdIsMissing() throws {
        let request = try buildFunctionOutputsRequest(
            previousResponseID: nil,
            conversationID: "conv_789"
        )

        XCTAssertEqual(request["conversation"] as? String, "conv_789")
        XCTAssertNil(request["previous_response_id"])
    }

    func testFunctionOutputsRequestNormalizesModelAlias() throws {
        let request = try buildFunctionOutputsRequest(model: "gpt-5.4-thinking")

        XCTAssertEqual(request["model"] as? String, "gpt-5.4")
    }

    func testCustomInputOverridesDefaultMessages() {
        let prompt = Prompt.defaultPrompt()
        let custom: [[String: Any]] = [["role": "user", "content": "preset"]]

        let request = service.testing_buildRequestObject(
            for: prompt,
            userMessage: nil,
            customInput: custom
        )

        let input = request["input"] as? [[String: Any]]
        XCTAssertEqual(input?.first?["content"] as? String, "preset")
        XCTAssertEqual(input?.first?["role"] as? String, "user")
    }
    func testAstraSupportsToolsAndNormalizesLegacyEffortWithoutSampling() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-6-astra"
        prompt.reasoningEffort = "none"
        prompt.reasoningSummary = "auto"
        prompt.temperature = 0.7
        let request = buildRequest(prompt: prompt)
        XCTAssertEqual((request["reasoning"] as? [String: Any])?["effort"] as? String, "low")
        XCTAssertEqual((request["reasoning"] as? [String: Any])?["summary"] as? String, "auto")
        XCTAssertNil(request["temperature"])
        XCTAssertNil(request["top_p"])
        XCTAssertTrue(((request["tools"] as? [[String: Any]]) ?? []).contains { $0["type"] as? String == "web_search" })
        XCTAssertFalse(CurrentModelCatalog.reasoningEfforts(for: "gpt-6-astra").contains("none"))
        XCTAssertFalse(CurrentModelCatalog.reasoningEfforts(for: "gpt-5.6-sol").contains("minimal"))
    }

    func testModernControlsApplyToInitialAndToolContinuationRequests() throws {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-6-astra"
        prompt.currentOptions.automaticCompaction = true
        prompt.currentOptions.compactThreshold = 120_000
        prompt.currentOptions.reasoningContext = "all_turns"
        prompt.currentOptions.reasoningMode = "pro"
        for request in [buildRequest(prompt: prompt), try buildFunctionOutputsRequest(prompt: prompt, model: "gpt-6-astra", previousResponseID: "resp_test")] {
            let management = request["context_management"] as? [[String: Any]]
            XCTAssertEqual(management?.first?["compact_threshold"] as? Int, 120_000)
            XCTAssertEqual((request["reasoning"] as? [String: Any])?["context"] as? String, "all_turns")
            XCTAssertEqual((request["reasoning"] as? [String: Any])?["mode"] as? String, "pro")
        }
        prompt.openAIModel = "gpt-4o"
        XCTAssertNil(buildRequest(prompt: prompt)["context_management"])
    }

    func testToolSearchDefersFunctionsAndHostedShellCanStandAlone() {
        var prompt = Prompt.defaultPrompt()
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableWebSearch = false
        prompt.enableCodeInterpreter = false
        prompt.enableFileSearch = false
        prompt.enableImageGeneration = false
        prompt.enableMCPTool = false
        prompt.currentOptions.hostedShell = true
        var tools = buildRequest(prompt: prompt)["tools"] as? [[String: Any]]
        XCTAssertEqual(tools?.count, 1)
        XCTAssertEqual(tools?.first?["type"] as? String, "shell")
        XCTAssertEqual((tools?.first?["environment"] as? [String: Any])?["type"] as? String, "container_auto")
        prompt.enableCustomTool = true
        prompt.currentOptions.toolSearch = true
        tools = buildRequest(prompt: prompt)["tools"] as? [[String: Any]]
        XCTAssertTrue(tools?.contains { $0["type"] as? String == "tool_search" } == true)
        XCTAssertEqual(tools?.first { $0["type"] as? String == "function" }?["defer_loading"] as? Bool, true)
    }

    @MainActor
    func testCompactedWindowPreservesOpaqueItemsAndOnlyPrependsOnce() throws {
        var prompt = Prompt.defaultPrompt()
        prompt.compactedInputJSON = #"[{"type":"compaction","id":"cmp_123","encrypted_content":"opaque"},{"type":"message","role":"assistant","phase":"final_answer","content":[{"type":"output_text","text":"Retained"}]}]"#
        let first = buildRequest(prompt: prompt)
        let input = try XCTUnwrap(first["input"] as? [[String: Any]])
        XCTAssertEqual(input.first?["encrypted_content"] as? String, "opaque")
        XCTAssertEqual(input[1]["phase"] as? String, "final_answer")
        let continued = buildRequest(prompt: prompt, previousResponseID: "resp_after_compaction")
        XCTAssertFalse((continued["input"] as? [[String: Any]] ?? []).contains { $0["type"] as? String == "compaction" })
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(prompt)) as? [String: Any]
        XCTAssertNil(encoded?["compactedInputJSON"], "Conversation context must never leak into a saved preset")
    }

    func testImageTwoTransparencyAndPartialPreviews() {
        var prompt = Prompt.defaultPrompt()
        prompt.imageGenerationBackground = "transparent"
        prompt.imageGenerationOutputFormat = "jpeg"
        prompt.currentOptions.partialImages = 9
        prompt.currentOptions.imageAction = "edit"
        let tool = (buildRequest(prompt: prompt, stream: true)["tools"] as? [[String: Any]])?.first { $0["type"] as? String == "image_generation" }
        XCTAssertEqual(tool?["model"] as? String, CurrentModelCatalog.imageModel)
        XCTAssertEqual(tool?["output_format"] as? String, "png")
        XCTAssertEqual(tool?["partial_images"] as? Int, 3)
        XCTAssertEqual(tool?["action"] as? String, "edit")
        let nonStreamingTool = (buildRequest(prompt: prompt)["tools"] as? [[String: Any]])?.first { $0["type"] as? String == "image_generation" }
        XCTAssertNil(nonStreamingTool?["partial_images"])
        let count = ResponsesAPIClient.tokenCountBody(from: buildRequest(prompt: prompt, stream: true))
        XCTAssertNil((count["tools"] as? [[String: Any]])?.first { $0["type"] as? String == "image_generation" }?["partial_images"])
    }

    @MainActor
    func testModernOptionsAreBackwardCompatibleAndOptIn() throws {
        let prompt = Prompt.defaultPrompt()
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(prompt)) as? [String: Any])
        json.removeValue(forKey: "modernOptions")
        let restored = try JSONDecoder().decode(Prompt.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertFalse(restored.currentOptions.toolSearch)
        XCTAssertFalse(restored.currentOptions.automaticCompaction)
        XCTAssertNil(buildRequest(prompt: restored)["prompt_cache_options"], "Do not enable cache writes for short requests")
    }

    func testModelSnapshotCapabilitiesDoNotLeakToUnknownFamilies() {
        XCTAssertTrue(CurrentModelCatalog.isModern("gpt-6-astra-2026-09-03"))
        XCTAssertFalse(CurrentModelCatalog.isModern("gpt-6-astra-audio"))
        XCTAssertTrue(CurrentModelCatalog.isRetired("computer-use-preview"))
        XCTAssertFalse(CurrentModelCatalog.recommended.contains("computer-use-preview"))
    }

    func testGPT6SolAndLunaAreCurrentModelsWithTheFullReasoningRange() {
        for model in ["gpt-6-sol", "gpt-6-luna"] {
            XCTAssertTrue(CurrentModelCatalog.isModern(model), model)
            XCTAssertTrue(CurrentModelCatalog.recommended.contains(model), model)
            XCTAssertEqual(CurrentModelCatalog.reasoningEfforts(for: model), ["none", "low", "medium", "high", "xhigh", "max"])
            let capabilities = ModelCompatibilityService.shared.getCapabilities(for: model)
            XCTAssertNotNil(capabilities, "\(model) must appear in the model picker")
            XCTAssertTrue(ModelCompatibilityService.shared.isToolSupported(.computer, for: model))
            XCTAssertEqual(ModelCompatibilityService.shared.defaultReasoningEffort(for: model), "medium")

            var prompt = Prompt.defaultPrompt()
            prompt.openAIModel = model
            prompt.reasoningEffort = "none"
            prompt.temperature = 0.7
            let request = buildRequest(prompt: prompt)
            XCTAssertEqual(request["model"] as? String, model)
            XCTAssertEqual((request["reasoning"] as? [String: Any])?["effort"] as? String, "none")
            XCTAssertNil(request["temperature"])
            XCTAssertTrue(((request["tools"] as? [[String: Any]]) ?? []).contains { $0["type"] as? String == "web_search" })
        }
        XCTAssertEqual(CurrentModelCatalog.defaultModel, "gpt-6.2-sol")
        XCTAssertEqual(Prompt.defaultPrompt().openAIModel, "gpt-6.2-sol")
        XCTAssertFalse(CurrentModelCatalog.supportsAsyncTools("gpt-6-sol"))
        XCTAssertTrue(CurrentModelCatalog.supportsAsyncTools("gpt-6-astra-2026-09-03"))
    }

    /// GPT-6.1 Sol, released September 29, 2026: model page and GPT-6 guide checked that day.
    func testGPT61SolIsInEveryModelMenuWithItsDocumentedSettings() {
        let model = "gpt-6.1-sol"
        XCTAssertTrue(CurrentModelCatalog.recommended.contains(model))
        XCTAssertTrue(CurrentModelCatalog.selectionModels(including: CurrentModelCatalog.defaultModel).contains(model))
        XCTAssertEqual(CurrentModelCatalog.reasoningEfforts(for: model), ["low", "medium", "high", "xhigh", "max"])
        XCTAssertTrue(CurrentModelCatalog.supportsPro(model))
        XCTAssertTrue(CurrentModelCatalog.supportsAsyncTools(model))
        XCTAssertEqual(CurrentModelCatalog.description(for: model), "Near-Astra performance at a lower cost")
        XCTAssertNotNil(ModelCompatibilityService.shared.getCapabilities(for: model))
        XCTAssertEqual(ModelCompatibilityService.shared.defaultReasoningEffort(for: model), "medium")

        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = model
        prompt.reasoningEffort = "none"
        prompt.currentOptions.reasoningMode = "pro"
        let reasoning = buildRequest(prompt: prompt)["reasoning"] as? [String: Any]
        XCTAssertEqual(reasoning?["effort"] as? String, "low", "GPT-6.1 Sol rejects none")
        XCTAssertEqual(reasoning?["mode"] as? String, "pro")
    }

    func testModelMenusListTheAccountsNewerModelsFirst() {
        let listing = ["gpt-4o", "gpt-6-sol", "gpt-6.2-sol", "gpt-6.2-sol-2026-10-06", "gpt-7-luna", "gpt-6.2-sol-audio",
                       "gpt-image-2.5-flare", "o3", "gpt-5.6-cyber", "gpt-6.2-sol"]
        let account = CurrentModelCatalog.currentAccountModels(listing)
        XCTAssertEqual(account, ["gpt-7-luna", "gpt-6.2-sol", "gpt-6-sol"], "current general models only, newest first, no snapshots")

        let menu = CurrentModelCatalog.selectionModels(including: "gpt-6-sol", account: account)
        XCTAssertEqual(Array(menu.prefix(3)), ["gpt-7-luna", "gpt-6.2-sol", "gpt-6.3-astra"])
        XCTAssertEqual(menu.filter { $0 == "gpt-6-sol" }.count, 1, "a model the catalog lists appears once")
        XCTAssertEqual(CurrentModelCatalog.selectionModels(including: "gpt-6-sol"), CurrentModelCatalog.recommended + CurrentModelCatalog.legacy)
    }

    func testLaterGeneralReleasesAreRecognizedButSpecializedModelsAreNot() {
        for model in ["gpt-6.1-sol", "gpt-7", "gpt-7-luna-2027-03-01", "GPT-6-SOL", "gpt-5.6", "gpt-5.6-terra-2026-06-01"] {
            XCTAssertTrue(CurrentModelCatalog.isModern(model), model)
        }
        for model in ["gpt-5.6-cyber", "gpt-realtime-2.1", "gpt-image-2.5-flare", "gpt-6-sol-transcribe", "gpt-live-1",
                      "gpt-5.5", "gpt-oss-120b", "gpt-6-astra-audio", "gpt-4o", "o3", "gpt-6-sol-mini-preview", "gpt-daybreak-red-latest"] {
            XCTAssertFalse(CurrentModelCatalog.isModern(model), model)
        }
        // A later release starts at low until its model page is checked: `none` returns HTTP 400 where unsupported.
        XCTAssertEqual(CurrentModelCatalog.reasoningEfforts(for: "gpt-6.2-sol").first, "low")
        XCTAssertEqual(CurrentModelCatalog.reasoningEfforts(for: "gpt-7-astra").first, "low")
        XCTAssertGreaterThan(CurrentModelCatalog.priority("gpt-7-sol"), CurrentModelCatalog.priority("gpt-6-sol"))
        XCTAssertGreaterThan(CurrentModelCatalog.priority("gpt-6-sol"), CurrentModelCatalog.priority("gpt-5.6-sol"))
        XCTAssertEqual(CurrentModelCatalog.family("gpt-6-luna-2026-09-22"), "gpt-6-luna")
        XCTAssertEqual(CurrentModelCatalog.description(for: "gpt-6.8-sol"), "Current generation model")
        for retiring in ["gpt-5", "gpt-5-mini", "gpt-5-nano", "o3"] {
            XCTAssertFalse(CurrentModelCatalog.legacy.contains(retiring), retiring)
        }
    }

    func testImageQualityFollowsTheChosenImageModel() {
        XCTAssertTrue(CurrentModelCatalog.supportsExtendedImageQuality("gpt-image-2.5-sunburst-2026-09-08"))
        XCTAssertFalse(CurrentModelCatalog.supportsExtendedImageQuality("gpt-image-2"))
        XCTAssertEqual(CurrentModelCatalog.normalizedImageQuality("max", model: "gpt-image-2"), "high")
        XCTAssertEqual(CurrentModelCatalog.normalizedImageQuality("max", model: "gpt-image-2.5-flare"), "max")
        XCTAssertEqual(CurrentModelCatalog.normalizedImageQuality("hd", model: "gpt-image-2.5-flare"), "auto")

        var prompt = Prompt.defaultPrompt()
        prompt.enableImageGeneration = true
        prompt.imageGenerationQuality = "max"
        func imageTool() -> [String: Any]? {
            (buildRequest(prompt: prompt)["tools"] as? [[String: Any]])?.first { $0["type"] as? String == "image_generation" }
        }
        prompt.imageGenerationModel = "gpt-image-2.5-sunburst"
        XCTAssertEqual(imageTool()?["quality"] as? String, "max")
        prompt.imageGenerationModel = "gpt-image-2"
        XCTAssertEqual(imageTool()?["quality"] as? String, "high", "gpt-image-2 rejects max; send the nearest accepted value")
    }

    func testRetiringRealtimeModelsMoveToTheCurrentDefault() {
        XCTAssertEqual(CurrentModelCatalog.supportedRealtimeModel("gpt-realtime"), "gpt-realtime-2.1")
        XCTAssertEqual(CurrentModelCatalog.supportedRealtimeModel("gpt-realtime-mini"), "gpt-realtime-2.1")
        XCTAssertEqual(CurrentModelCatalog.supportedRealtimeModel("gpt-realtime-2.1-mini"), "gpt-realtime-2.1-mini")
    }

    func testLiveSessionsStartWithSessionStartAndMapOntoVoiceEvents() {
        XCTAssertTrue(RealtimeService.isLiveModel("gpt-live-1"))
        XCTAssertFalse(RealtimeService.isLiveModel("gpt-realtime-2.1"))
        XCTAssertTrue(CurrentModelCatalog.realtimeModels.contains("gpt-live-1"))
        XCTAssertEqual(CurrentModelCatalog.supportedRealtimeModel("gpt-live-1"), "gpt-live-1")
        let start = RealtimeService.liveStartEvent(model: "gpt-live-1", voice: "not-a-voice", instructions: "Be brief")
        XCTAssertEqual(start["type"] as? String, "session.start")
        let session = start["session"] as? [String: Any]
        XCTAssertEqual(session?["model"] as? String, "gpt-live-1")
        XCTAssertEqual(session?["instructions"] as? String, "Be brief")
        let audio = session?["audio"] as? [String: Any]
        XCTAssertEqual((audio?["format"] as? [String: Any])?["rate"] as? Int, 24000)
        XCTAssertEqual((audio?["output"] as? [String: Any])?["voice"] as? String, "marin")
        XCTAssertNil(session?["type"], "Live sessions have no Realtime session type")
        XCTAssertEqual(RealtimeService.normalizedLiveEvent(["type": "session.started"])["type"] as? String, "session.updated")
        XCTAssertEqual(RealtimeService.normalizedLiveEvent(["type": "session.output_audio.delta", "delta": "AAA="])["type"] as? String, "response.output_audio.delta")
        XCTAssertEqual(RealtimeService.normalizedLiveEvent(["type": "session.output_transcript.delta"])["type"] as? String, "live.output_transcript.delta")
        XCTAssertEqual(RealtimeService.normalizedLiveEvent(["type": "error"])["type"] as? String, "error")
    }

    func testCurrentResponsesOptionsReachTheRequest() {
        var prompt = Prompt.defaultPrompt()
        prompt.enableAppleIntegrations = false
        prompt.enableNotionIntegration = false
        prompt.enableMCPTool = false
        prompt.enableWebSearch = true
        prompt.enableCodeInterpreter = true
        prompt.enableImageGeneration = true
        prompt.imageGenerationOutputFormat = "webp"
        prompt.enableFileSearch = true
        prompt.selectedVectorStoreIds = "vs_one"
        prompt.fileSearchRanker = "default_2024_08_21"
        prompt.fileSearchScoreThreshold = 0.4
        prompt.currentOptions.moderationModel = "omni-moderation-latest"
        prompt.currentOptions.moderationOutputMode = "block"
        prompt.currentOptions.webSearchExternalAccess = false
        prompt.currentOptions.codeInterpreterMemoryLimit = "4g"
        prompt.currentOptions.imageInputFidelity = "high"
        prompt.currentOptions.imageOutputCompression = 80
        prompt.currentOptions.hybridEmbeddingWeight = 0.7
        prompt.currentOptions.hybridTextWeight = 0.3
        prompt.webSearchAllowedDomains = "example.com"
        prompt.webSearchBlockedDomains = "blocked.example"
        let request = buildRequest(prompt: prompt)
        let moderation = request["moderation"] as? [String: Any]
        XCTAssertEqual(moderation?["model"] as? String, "omni-moderation-latest")
        XCTAssertEqual(((moderation?["policy"] as? [String: Any])?["input"] as? [String: Any])?["mode"] as? String, "score")
        XCTAssertEqual(((moderation?["policy"] as? [String: Any])?["output"] as? [String: Any])?["mode"] as? String, "block")
        let tools = request["tools"] as? [[String: Any]] ?? []
        func tool(_ type: String) -> [String: Any]? { tools.first { $0["type"] as? String == type } }
        XCTAssertEqual(tool("web_search")?["external_web_access"] as? Bool, false)
        let filters = tool("web_search")?["filters"] as? [String: Any]
        XCTAssertEqual(filters?["allowed_domains"] as? [String], ["example.com"])
        XCTAssertEqual(filters?["blocked_domains"] as? [String], ["blocked.example"])
        XCTAssertEqual((tool("code_interpreter")?["container"] as? [String: Any])?["memory_limit"] as? String, "4g")
        XCTAssertEqual(tool("image_generation")?["input_fidelity"] as? String, "high")
        XCTAssertEqual(tool("image_generation")?["output_compression"] as? Int, 80)
        let ranking = tool("file_search")?["ranking_options"] as? [String: Any]
        XCTAssertEqual(ranking?["ranker"] as? String, "default-2024-11-15")
        XCTAssertEqual((ranking?["hybrid_search"] as? [String: Any])?["embedding_weight"] as? Double, 0.7)
        XCTAssertFalse(tools.contains { ($0["type"] as? String)?.hasSuffix("_preview") == true })

        let defaults = buildRequest(prompt: Prompt.defaultPrompt())
        XCTAssertNil(defaults["moderation"])
        XCTAssertNil(((defaults["tools"] as? [[String: Any]]) ?? []).first { $0["type"] as? String == "web_search" }?["external_web_access"])
    }

    func testWorkbenchCoversCurrentEndpointsAndExcludesDeprecatedAPIs() throws {
        let paths = try APIWorkbenchView.Endpoint.allCases.map { try $0.path(id: "id_1") }
        for expected in ["/responses", "/responses/input_tokens", "/responses/compact", "/responses/id_1", "/conversations/id_1/items",
                         "/models", "/moderations", "/embeddings", "/vector_stores/id_1/search", "/containers", "/batches/id_1/cancel",
                         "/realtime/client_secrets", "/audio/voice_consents", "/decisions"] {
            XCTAssertTrue(paths.contains(expected), expected)
        }
        for retired in ["/assistants", "/threads", "/prompts", "/evals", "/fine_tuning", "/images/variations", "/videos", "/chat/completions"] {
            XCTAssertFalse(paths.contains { $0.hasPrefix(retired) }, retired)
        }
        XCTAssertEqual(APIWorkbenchView.Endpoint.deleteFile.method, "DELETE")
        XCTAssertEqual(try APIWorkbenchView.Endpoint.retrieveModel.path(id: "gpt-5.6-sol"), "/models/gpt-5.6-sol")
        XCTAssertThrowsError(try APIWorkbenchView.Endpoint.retrieveFile.path(id: "../x"))
        XCTAssertEqual(APIWorkbenchView.Endpoint(rawValue: "Create response"), .responses, "Saved drafts keep their endpoint")
    }

    func testReviewFindingsGPT4oMiniFineTunesBlockedDomainsAndVoiceNotes() throws {
        XCTAssertNotNil(ModelCompatibilityService.shared.getCapabilities(for: "gpt-4o-mini"))
        XCTAssertNotNil(ModelCompatibilityService.shared.getCapabilities(for: "gpt-4o-mini-2024-07-18"))
        XCTAssertFalse(CurrentModelCatalog.isRetired("ft:gpt-4.1-mini-2025-04-14:org::abc123"), "Fine-tuned inference continues until its base model retires")
        XCTAssertNil(ModelCompatibilityService.shared.getCapabilities(for: "gpt-5.2-codex"), "Only dated snapshots inherit a family")

        var prompt = Prompt.defaultPrompt()
        prompt.systemInstructions = "Answer as a travel agent."
        prompt.enableWebSearch = true
        prompt.webSearchBlockedDomains = "reddit.com, example.org"
        prompt.openAIModel = "gpt-6-sol"
        let built = buildRequest(prompt: prompt)
        XCTAssertEqual(built["instructions"] as? String, "Answer as a travel agent.", "blocked domains are a web_search filter now")
        let web = (built["tools"] as? [[String: Any]])?.first { $0["type"] as? String == "web_search" }
        XCTAssertEqual((web?["filters"] as? [String: Any])?["blocked_domains"] as? [String], ["reddit.com", "example.org"])

        let request = OpenAIService.transcriptionRequest(audio: Data([1, 2, 3]), fileName: "voice-note.wav", apiKey: "test")
        XCTAssertEqual(request.url?.absoluteString, "https://api.openai.com/v1/audio/transcriptions")
        XCTAssertTrue(request.value(forHTTPHeaderField: "Content-Type")?.hasPrefix("multipart/form-data; boundary=") == true)
        let body = String(decoding: try XCTUnwrap(request.httpBody), as: UTF8.self)
        XCTAssertTrue(body.contains("name=\"model\"\r\n\r\ngpt-transcribe"))
        XCTAssertTrue(body.contains("filename=\"voice-note.wav\""))
    }

    func testTokenCountExcludesGenerationAndTransportFields() {
        let body = ResponsesAPIClient.tokenCountBody(from: ["model": "gpt-6-astra", "input": "Hi", "stream": true, "background": true, "store": false, "max_output_tokens": 50, "tools": [["type": "web_search"]]])
        XCTAssertEqual(Set(body.keys), ["model", "input", "tools"])
    }

    func testRealtimeUsesCurrentNestedAudioSchemaAndValidVoice() {
        let session = RealtimeService.sessionConfiguration(voice: "fable", instructions: "Be brief", textOnly: false)
        XCTAssertNil(session["input_audio_transcription"])
        XCTAssertEqual(session["output_modalities"] as? [String], ["audio"])
        let audio = session["audio"] as? [String: Any]
        let input = audio?["input"] as? [String: Any]
        XCTAssertEqual((input?["transcription"] as? [String: Any])?["model"] as? String, "gpt-live-transcribe")
        XCTAssertEqual((audio?["output"] as? [String: Any])?["voice"] as? String, "marin")
    }

    @MainActor
    func testNativeOrchestrationGatesIncompatibleParametersAndToolRoutes() {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = "gpt-6-astra"
        prompt.enableCustomTool = true
        prompt.customToolName = "read_echo"
        prompt.customToolExecutionType = "echo"
        prompt.currentOptions.customToolFormat = "text"
        prompt.currentOptions.multiAgent = true
        prompt.currentOptions.asyncTools = true
        prompt.currentOptions.maxSubagents = 99
        prompt.reasoningSummary = "detailed"
        prompt.maxToolCalls = 8
        let request = buildRequest(prompt: prompt, stream: true)
        XCTAssertNil((request["reasoning"] as? [String: Any])?["summary"])
        XCTAssertNil(request["max_tool_calls"])
        XCTAssertEqual(request["parallel_tool_calls"] as? Bool, false)
        XCTAssertEqual((request["multi_agent"] as? [String: Any])?["max_concurrent_subagents"] as? Int, 8)
        let custom = (request["tools"] as? [[String: Any]])?.first { $0["name"] as? String == "read_echo" }
        XCTAssertEqual(custom?["type"] as? String, "custom")
        XCTAssertEqual(custom?["async"] as? Bool, true)
        XCTAssertNil(custom?["parameters"])
        prompt.currentOptions.programmaticTools = true
        let programmatic = buildRequest(prompt: prompt)
        let programTool = (programmatic["tools"] as? [[String: Any]])?.first { $0["name"] as? String == "read_echo" }
        XCTAssertNil(programTool?["async"])
        XCTAssertEqual(programTool?["allowed_callers"] as? [String], ["direct", "programmatic"])
        prompt.customToolExecutionType = "webhook"
        let webhook = (buildRequest(prompt: prompt)["tools"] as? [[String: Any]])?.first { $0["name"] as? String == "read_echo" }
        XCTAssertNil(webhook?["async"])
        XCTAssertNil(webhook?["allowed_callers"])
        prompt.enableComputerUse = true
        let computerRequest = buildRequest(prompt: prompt)
        XCTAssertNil(computerRequest["multi_agent"])
        XCTAssertFalse((computerRequest["tools"] as? [[String: Any]] ?? []).contains { $0["type"] as? String == "programmatic_tool_calling" })
    }

}

@testable import OpenResponses

/// POST /v1/decisions request building and answer decoding, against the shapes in OpenAI's API reference
/// (developers.openai.com/api/reference/resources/decisions/methods/create, read 2026-11-13).
@MainActor
final class DecisionsTests: XCTestCase {
    func testExampleBodyMatchesTheReferenceShape() throws {
        let body = DecisionsRequest.example.body
        XCTAssertEqual(body["model"] as? String, "gpt-6-luna")
        XCTAssertTrue(body["input"] is String, "Text-only input is sent as a plain string")
        let questions = try XCTUnwrap(body["questions"] as? [[String: Any]])
        XCTAssertEqual(questions.map { $0["type"] as? String }, ["choice", "predicate", "score"])
        XCTAssertEqual(questions.map { $0["name"] as? String }, ["department", "asks_for_refund", "urgency"])
        let choices = try XCTUnwrap(questions[0]["choices"] as? [[String: Any]])
        XCTAssertEqual(choices.first?["value"] as? String, "billing")
        XCTAssertEqual(choices.first?["description"] as? String, "Payments, invoices, and refunds.")
        XCTAssertNil(questions[1]["choices"]); XCTAssertNil(questions[1]["levels"])
        let levels = try XCTUnwrap(questions[2]["levels"] as? [[String: Any]])
        XCTAssertEqual(levels.map { $0["label"] as? String }, ["Low", "Medium", "High"])
        XCTAssertNil(DecisionsRequest.example.problem)
        XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: body))
    }

    func testImageInputBecomesAUserMessageWithTextThenImage() throws {
        var request = DecisionsRequest(input: "Inspect the product in this photo.", imageDataURL: "data:image/jpeg;base64,AAAA",
                                       questions: [DecisionQuestion(kind: .predicate, instructions: "Is it damaged?")])
        let input = try XCTUnwrap(request.body["input"] as? [[String: Any]])
        XCTAssertEqual(input.first?["role"] as? String, "user")
        let content = try XCTUnwrap(input.first?["content"] as? [[String: Any]])
        XCTAssertEqual(content.map { $0["type"] as? String }, ["input_text", "input_image"])
        XCTAssertEqual(content[1]["image_url"] as? String, "data:image/jpeg;base64,AAAA")
        request.input = ""
        XCTAssertNil(request.problem, "An image alone is enough input")
    }

    func testEmptyNamesAreFilledSoEveryAnswerCanBeMatched() throws {
        let request = DecisionsRequest(input: "x", questions: [DecisionQuestion(kind: .predicate, instructions: "A?"),
                                                              DecisionQuestion(kind: .predicate, name: "  ", instructions: "B?")])
        let questions = try XCTUnwrap(request.body["questions"] as? [[String: Any]])
        XCTAssertEqual(questions.map { $0["name"] as? String }, ["question_1", "question_2"])
    }

    func testProblemsNameWhatOpenAIWouldReject() {
        func problem(_ questions: [DecisionQuestion], input: String = "x") -> String? {
            DecisionsRequest(input: input, questions: questions).problem
        }
        let ok = DecisionQuestion(kind: .predicate, name: "a", instructions: "A?")
        XCTAssertEqual(problem([ok], input: " \n"), "Add some input to evaluate.")
        XCTAssertEqual(problem([]), "Add at least one question.")
        XCTAssertEqual(problem(Array(repeating: ok, count: 401).enumerated().map { var q = $0.element; q.name = "q\($0.offset)"; return q }),
                       "Ask at most 400 questions per request.")
        XCTAssertEqual(problem([DecisionQuestion(kind: .predicate)]), "Question 1 needs instructions.")
        XCTAssertEqual(problem([ok, ok]), "Two questions are named a. Give each a different name.")
        XCTAssertEqual(problem([DecisionQuestion(kind: .choice, instructions: "?", options: [DecisionOption(value: "a")])]),
                       "Question 1 needs 2 to 255 choices.")
        XCTAssertEqual(problem([DecisionQuestion(kind: .choice, instructions: "?", options: [DecisionOption(value: "a"), DecisionOption(value: " a ")])]),
                       "Question 1 has two choices with the same value.")
        XCTAssertEqual(problem([DecisionQuestion(kind: .choice, instructions: "?", options: [DecisionOption(value: "a"), DecisionOption(value: "")])]),
                       "Question 1 has a choice with no value.")
        XCTAssertEqual(problem([DecisionQuestion(kind: .score, instructions: "?", options: Array(repeating: DecisionOption(value: "L"), count: 11))]),
                       "Question 1 needs 2 to 10 levels.")
        XCTAssertNil(problem([DecisionQuestion(kind: .score, instructions: "?", options: [DecisionOption(value: "L"), DecisionOption(value: "L")])]),
                     "Score levels may repeat a label; only choices must be unique")
    }

    func testDecodesEveryAnswerTypeFromTheReference() {
        let json: [String: Any] = [
            "model": "gpt-6-luna",
            "answers": [
                ["type": "predicate", "name": "visible_damage", "probability": 0.92],
                ["type": "choice", "name": "department", "choice": "billing", "confidence": 0.93,
                 "probabilities": [["value": "billing", "probability": 0.95], ["value": "other", "probability": 0.05]]],
                ["type": "score", "name": "severity", "score": 1.1, "confidence": 0.55,
                 "probabilities": [["value": 0, "label": "Cosmetic", "probability": 0.1], ["value": 1, "label": "Workaround available", "probability": 0.7],
                                   ["value": 2, "label": "Fully blocked", "probability": 0.2]]],
                ["type": "refusal", "name": NSNull()],
                ["type": "choice", "name": "flag", "choice": true, "confidence": 1, "probabilities": [["value": true, "probability": 1]]],
                ["type": "ranking", "name": "future"]
            ],
            "usage": ["input_tokens": 42, "input_tokens_details": ["cached_tokens": 0, "cache_write_tokens": 0], "output_tokens": 0, "total_tokens": 42]
        ]
        let result = DecisionsResult(json: json)
        XCTAssertEqual(result.answers, [
            .predicate(name: "visible_damage", probability: 0.92),
            .choice(name: "department", choice: "billing", confidence: 0.93,
                    bars: [.init(label: "billing", probability: 0.95), .init(label: "other", probability: 0.05)]),
            .score(name: "severity", score: 1.1, confidence: 0.55,
                   bars: [.init(label: "Cosmetic", probability: 0.1), .init(label: "Workaround available", probability: 0.7),
                          .init(label: "Fully blocked", probability: 0.2)]),
            .refusal(name: nil),
            .choice(name: "flag", choice: "true", confidence: 1, bars: [.init(label: "true", probability: 1)]),
            .unknown(name: "future", type: "ranking")
        ])
        XCTAssertEqual(result.inputTokens, 42)
        XCTAssertEqual(result.estimatedCost ?? 0, 0.0000042, accuracy: 1e-12)
        XCTAssertNil(DecisionsResult(model: "m", answers: [], inputTokens: 2_000, cachedTokens: 1_500).estimatedCost,
                     "Cached tokens have their own rate, so no single-rate estimate is shown")
    }

    func testQuestionsSurviveARoundTripThroughSavedData() throws {
        let questions = DecisionsRequest.example.questions
        let decoded = try JSONDecoder().decode([DecisionQuestion].self, from: JSONEncoder().encode(questions))
        XCTAssertEqual(decoded, questions)
    }

    func testImagesAreResizedToAJPEGDataURL() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 3000, height: 1000)).image { context in
            UIColor.red.setFill(); context.fill(CGRect(x: 0, y: 0, width: 3000, height: 1000))
        }
        let url = try XCTUnwrap(DecisionsView.dataURL(for: image))
        XCTAssertTrue(url.hasPrefix("data:image/jpeg;base64,"))
        let data = try XCTUnwrap(Data(base64Encoded: String(url.dropFirst("data:image/jpeg;base64,".count))))
        let decoded = try XCTUnwrap(UIImage(data: data))
        XCTAssertEqual(decoded.size.width * decoded.scale, 1536)
        XCTAssertEqual(decoded.size.height * decoded.scale, 512)
    }

    func testWorkbenchSendsTheSameExample() throws {
        XCTAssertEqual(try APIWorkbenchView.Endpoint.decision.path(id: ""), "/decisions")
        XCTAssertEqual(APIWorkbenchView.Endpoint.decision.method, "POST")
        XCTAssertFalse(APIWorkbenchView.Endpoint.decision.needsID)
        let example = try XCTUnwrap(APIWorkbenchView.Endpoint.decision.exampleBody)
        XCTAssertEqual(example["model"] as? String, CurrentModelCatalog.decisionsModel)
        XCTAssertEqual((example["questions"] as? [Any])?.count, 3)
        XCTAssertEqual(APIWorkbenchView.Endpoint(rawValue: "Create decision"), .decision)
    }
}

extension DecisionsTests {
    /// Draws the three answer cards from the reference examples and saves the picture to the app's tmp folder as
    /// decisions-answers.png, so the bars can be looked at without a live key.
    func testAnswerCardsRender() throws {
        let questions = DecisionsRequest.example.questions
        let answers: [DecisionsResult.Answer] = [
            .choice(name: "department", choice: "billing", confidence: 0.93,
                    bars: [.init(label: "billing", probability: 0.95), .init(label: "technical", probability: 0.02),
                           .init(label: "shipping", probability: 0.01), .init(label: "other", probability: 0.02)]),
            .predicate(name: "asks_for_refund", probability: 0.92),
            .score(name: "urgency", score: 1.1, confidence: 0.55,
                   bars: [.init(label: "Low", probability: 0.1), .init(label: "Medium", probability: 0.7), .init(label: "High", probability: 0.2)]),
            .refusal(name: "declined_example")
        ]
        let view = VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(answers.enumerated()), id: \.offset) { index, answer in
                AnswerView(answer: answer, question: questions.indices.contains(index) ? questions[index] : nil)
            }
        }
        .padding().frame(width: 360).background(Color.white)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.uiImage)
        XCTAssertGreaterThan(image.size.height, 300)
        try XCTUnwrap(image.pngData()).write(to: FileManager.default.temporaryDirectory.appendingPathComponent("decisions-answers.png"))
    }
}

/// The November 2026 OpenAI gaps (docs/research/openai-api-gaps-2026-11.md), against the docs read 2026-11-20.
final class OpenAIAPIGapTests: XCTestCase {
    private var service: OpenAIService!

    override func setUp() {
        super.setUp()
        service = OpenAIService()
        service.instructionsLedger = InstructionsLedger()
    }

    override func tearDown() {
        service = nil
        super.tearDown()
    }

    private func request(_ prompt: Prompt, previous: String? = nil, conversation: String? = nil) -> [String: Any] {
        service.testing_buildRequestObject(for: prompt, userMessage: "Hello", previousResponseId: previous, conversationId: conversation)
    }

    private func input(_ request: [String: Any]) -> [[String: Any]] { request["input"] as? [[String: Any]] ?? [] }

    private func developerTexts(_ request: [String: Any]) -> [String] {
        input(request).filter { $0["role"] as? String == "developer" }.compactMap { $0["content"] as? String }
    }

    private func prompt(model: String, instructions: String = "Answer as a travel agent.") -> Prompt {
        var prompt = Prompt.defaultPrompt()
        prompt.openAIModel = model
        prompt.systemInstructions = instructions
        return prompt
    }

    func testGPT62AndTerraAreCurrentAndGPT62SolIsTheDefault() {
        XCTAssertEqual(Array(CurrentModelCatalog.recommended.prefix(4)), ["gpt-6.2-sol", "gpt-6.3-astra", "gpt-6.2-astra", "gpt-6.1-terra"])
        XCTAssertEqual(CurrentModelCatalog.defaultModel, "gpt-6.2-sol")
        for model in ["gpt-6.2-sol", "gpt-6.2-astra"] {
            XCTAssertFalse(CurrentModelCatalog.reasoningEfforts(for: model).contains("none"), "\(model) rejects none")
            XCTAssertEqual(CurrentModelCatalog.normalizedEffort("none", model: model), "low")
            XCTAssertTrue(CurrentModelCatalog.supportsPro(model))
            XCTAssertTrue(CurrentModelCatalog.supportsAsyncTools(model))
        }
        XCTAssertEqual(CurrentModelCatalog.reasoningEfforts(for: "gpt-6.1-terra"), ["none", "low", "medium", "high", "xhigh", "max"])
        XCTAssertEqual(CurrentModelCatalog.description(for: "gpt-6-sol"), "Complex coding and agentic work")
        XCTAssertNil(ModelCatalogStore.builtIn.problem())
    }

    /// GPT-6.3 Astra, released December 11, 2026. Its model page, the GPT-6.3 guide ("GPT-6.3 Astra doesn't support Pro
    /// mode or Ultrafast mode") and the reasoning guide were read on 2026-12-19. Before 3.3 the app had no entry for
    /// it and assumed pro mode for every later release, so a preset in pro mode sent `reasoning.mode: "pro"`.
    func testGPT63AstraRequestLeavesOutProModeAndUltrafast() {
        let model = "gpt-6.3-astra"
        XCTAssertTrue(CurrentModelCatalog.recommended.contains(model))
        XCTAssertEqual(CurrentModelCatalog.entry(for: model)?.released, "2026-12-11")
        XCTAssertEqual(CurrentModelCatalog.reasoningEfforts(for: model), ["low", "medium", "high", "xhigh", "max"])
        XCTAssertFalse(CurrentModelCatalog.supportsPro(model))
        XCTAssertFalse(CurrentModelCatalog.supportsPro("gpt-6.3-astra-2026-12-11"), "a dated snapshot follows the model")
        XCTAssertTrue(CurrentModelCatalog.supportsAsyncTools(model), "async tool calling: GPT-6 Astra and later")
        XCTAssertEqual(CurrentModelCatalog.serviceTiers(for: model), ["auto", "default", "fast"], "no Flex, no Ultrafast")
        XCTAssertNotNil(ModelCompatibilityService.shared.getCapabilities(for: model))

        var pro = prompt(model: model)
        pro.reasoningEffort = "none"
        pro.reasoningSummary = "auto"
        pro.temperature = 0.7
        pro.currentOptions.reasoningMode = "pro"
        pro.serviceTier = "ultrafast"
        let sent = request(pro)
        let reasoning = sent["reasoning"] as? [String: Any]
        XCTAssertEqual(sent["model"] as? String, model)
        XCTAssertNil(reasoning?["mode"], "GPT-6.3 Astra doesn't support pro mode; leaving mode out runs standard")
        XCTAssertEqual(reasoning?["effort"] as? String, "low", "none is not among low, medium, high, xhigh, max")
        XCTAssertEqual(reasoning?["summary"] as? String, "auto")
        XCTAssertNil(sent["service_tier"], "Ultrafast is not offered, so the tier is left out and OpenAI uses Auto")
        XCTAssertNil(sent["temperature"])
        for effort in ["low", "medium", "high", "xhigh", "max"] {
            pro.reasoningEffort = effort
            XCTAssertEqual((request(pro)["reasoning"] as? [String: Any])?["effort"] as? String, effort)
        }
        pro.serviceTier = "flex"
        XCTAssertNil(request(pro)["service_tier"])
        pro.serviceTier = "fast"
        XCTAssertEqual(request(pro)["service_tier"] as? String, "fast", "Fast mode is supported")
        pro.currentOptions.multiAgent = true
        let multiAgent = request(pro)
        XCTAssertNotNil(multiAgent["multi_agent"], "Multi-agent is in beta with GPT-6.3 Astra")
        XCTAssertNil((multiAgent["reasoning"] as? [String: Any])?["mode"])

        // The same preset on GPT-6.2 Astra keeps both, so the settings are dropped only where the model lacks them.
        var previous = prompt(model: "gpt-6.2-astra")
        previous.currentOptions.reasoningMode = "pro"
        previous.serviceTier = "ultrafast"
        XCTAssertEqual((request(previous)["reasoning"] as? [String: Any])?["mode"] as? String, "pro")
        XCTAssertEqual(request(previous)["service_tier"] as? String, "ultrafast")

        // A release after 6.2 that the catalog does not list gets no pro mode either; one up to 6.2 still does.
        var unlisted = prompt(model: "gpt-6.4-sol")
        unlisted.currentOptions.reasoningMode = "pro"
        XCTAssertFalse(CurrentModelCatalog.supportsPro("gpt-6.4-sol"))
        XCTAssertFalse(CurrentModelCatalog.supportsPro("gpt-7-astra"))
        XCTAssertNil((request(unlisted)["reasoning"] as? [String: Any])?["mode"])
        XCTAssertNotNil((request(unlisted)["reasoning"] as? [String: Any])?["effort"])
        XCTAssertTrue(CurrentModelCatalog.proByVersion("gpt-6.2-terra"))
        XCTAssertFalse(CurrentModelCatalog.proByVersion("gpt-5.5"))
    }

    func testServiceTiersFollowTheModel() {
        XCTAssertEqual(CurrentModelCatalog.serviceTiers(for: "gpt-6.2-sol"), ["auto", "default", "fast", "ultrafast"])
        XCTAssertEqual(CurrentModelCatalog.serviceTiers(for: "gpt-6.2-astra-2026-11-17"), ["auto", "default", "fast", "ultrafast"])
        XCTAssertEqual(CurrentModelCatalog.serviceTiers(for: "gpt-6.1-terra"), ["auto", "default", "flex", "fast"])
        XCTAssertEqual(CurrentModelCatalog.serviceTiers(for: "gpt-6.1-sol"), ["auto", "default", "flex", "fast", "ultrafast"])
        XCTAssertEqual(CurrentModelCatalog.serviceTiers(for: "gpt-6-luna"), ["auto", "default", "flex", "fast"])
        XCTAssertFalse(CurrentModelCatalog.serviceTiers(for: "gpt-7-sol").contains("flex"), "no Flex on future models")

        var flexOn62 = prompt(model: "gpt-6.2-sol")
        flexOn62.serviceTier = "flex"
        XCTAssertNil(request(flexOn62)["service_tier"], "a tier the model does not offer is left out")
        var ultrafastOnSol = prompt(model: "gpt-6-sol")
        ultrafastOnSol.serviceTier = "ultrafast"
        XCTAssertNil(request(ultrafastOnSol)["service_tier"])
        ultrafastOnSol.openAIModel = "gpt-6.1-sol"
        XCTAssertEqual(request(ultrafastOnSol)["service_tier"] as? String, "ultrafast")
        ultrafastOnSol.serviceTier = "priority"
        XCTAssertEqual(request(ultrafastOnSol)["service_tier"] as? String, "priority")
        ultrafastOnSol.serviceTier = "scale"
        XCTAssertNil(request(ultrafastOnSol)["service_tier"], "scale is not a documented value")
    }

    func testPromptCacheLifetimeReachesTheRequest() {
        var prompt = prompt(model: "gpt-6.2-sol")
        prompt.promptCacheOptions = PromptCacheOptions(mode: "implicit", ttl: "12h")
        // The 12-hour lifetime is part of OpenResponses Pro (3.1); without Pro it is left out of the request.
        let before = ProAccess.isUnlocked
        defer { ProAccess.record(unlocked: before) }
        ProAccess.record(unlocked: true)
        let options = request(prompt)["prompt_cache_options"] as? [String: Any]
        XCTAssertEqual(options?["ttl"] as? String, "12h")
        XCTAssertEqual(options?["mode"] as? String, "implicit")
        ProAccess.record(unlocked: false)
        let locked = request(prompt)["prompt_cache_options"] as? [String: Any]
        XCTAssertNil(locked?["ttl"], "without Pro the 12-hour lifetime is not sent")
        XCTAssertEqual(locked?["mode"] as? String, "implicit")
    }

    func testBlockedDomainsAreAWebSearchFilterNotInstructions() throws {
        var prompt = prompt(model: "gpt-6-sol")
        prompt.enableWebSearch = true
        prompt.webSearchAllowedDomains = "https://Docs.Example.com/guide, nytimes.com"
        prompt.webSearchBlockedDomains = "reddit.com, https://www.Example.org/path?q=1, reddit.com\nquora.com."
        let built = request(prompt)
        let tools = try XCTUnwrap(built["tools"] as? [[String: Any]])
        let web = try XCTUnwrap(tools.first { $0["type"] as? String == "web_search" })
        let filters = try XCTUnwrap(web["filters"] as? [String: Any])
        XCTAssertEqual(filters["allowed_domains"] as? [String], ["docs.example.com", "nytimes.com"])
        XCTAssertEqual(filters["blocked_domains"] as? [String], ["reddit.com", "www.example.org", "quora.com"])
        XCTAssertFalse((built["instructions"] as? String ?? "").contains("reddit.com"))
        XCTAssertEqual(OpenAIService.bareDomain(" HTTP://news.ycombinator.com:443/item "), "news.ycombinator.com")
    }

    func testGPT62SendsInstructionsAsTheFirstDeveloperMessage() {
        var prompt = prompt(model: "gpt-6.2-sol")
        prompt.developerInstructions = "Use metric units."
        let built = request(prompt)
        XCTAssertNil(built["instructions"], "GPT-6.2 would bill top-level instructions uncached on every turn")
        XCTAssertEqual(input(built).first?["role"] as? String, "developer")
        XCTAssertEqual(input(built).first?["content"] as? String, "Answer as a travel agent.")
        XCTAssertEqual(developerTexts(built), ["Answer as a travel agent.", "Use metric units."])
        XCTAssertEqual(input(built).last?["role"] as? String, "user")

        let older = request(self.prompt(model: "gpt-6.1-sol"))
        XCTAssertEqual(older["instructions"] as? String, "Answer as a travel agent.")
        XCTAssertTrue(developerTexts(older).isEmpty)
    }

    func testChainedTurnsNeitherRepeatNorDropInstructions() {
        let prompt = prompt(model: "gpt-6.2-sol")
        _ = request(prompt)
        service.instructionsLedger.link(parent: nil, child: "resp_1")

        let second = request(prompt, previous: "resp_1")
        XCTAssertNil(second["instructions"], "the developer message is already in the chained history")
        XCTAssertTrue(developerTexts(second).isEmpty, "it is not sent again")
        service.instructionsLedger.link(parent: "resp_1", child: "resp_2")
        service.instructionsLedger.link(parent: "resp_2", child: "resp_3") // a tool round the app did not build
        XCTAssertEqual(service.instructionsLedger.carriedInstructions(after: "resp_3"), "Answer as a travel agent.")

        var edited = prompt
        edited.systemInstructions = "Answer as a chef."
        let changed = request(edited, previous: "resp_3")
        XCTAssertEqual(changed["instructions"] as? String, InstructionsPlacement.updatedPrefix + "Answer as a chef.")

        let unknown = request(prompt, previous: "resp_from_before_a_relaunch")
        XCTAssertEqual(unknown["instructions"] as? String, "Answer as a travel agent.", "unknown history: never dropped")
        let remote = request(prompt, conversation: "conv_1")
        XCTAssertEqual(remote["instructions"] as? String, "Answer as a travel agent.")
        XCTAssertTrue(developerTexts(remote).isEmpty)
    }

    func testPlacementWithReplacedInputStaysTopLevel() {
        let choice = InstructionsPlacement.choose(instructions: "Be brief.", model: "gpt-6.2-sol", previousResponseId: nil,
                                                  conversationId: nil, replacesInput: true, carried: nil)
        XCTAssertEqual(choice.placement, .topLevel("Be brief."))
        XCTAssertNil(choice.historyHolds)
        XCTAssertTrue(InstructionsPlacement.placesTopLevelAfterInput("gpt-7-luna"))
        XCTAssertFalse(InstructionsPlacement.placesTopLevelAfterInput("gpt-6.1-terra"))
        XCTAssertFalse(InstructionsPlacement.placesTopLevelAfterInput("gpt-6.2-sol-audio"))
    }

    func testMisalignmentStopIsRecognizedAndNeverRetried() {
        let body = #"{"error":{"type":"invalid_request_error","code":"misalignment_policy_violation","message":"Request stopped."}}"#
        XCTAssertTrue(OpenAIServiceError.isMisalignment(code: nil, message: body))
        XCTAssertTrue(OpenAIServiceError.isMisalignment(code: "misalignment_policy_violation"))
        XCTAssertFalse(OpenAIServiceError.isMisalignment(code: "insufficient_quota", message: "Access denied"))
        XCTAssertFalse(OpenAIServiceError.requestFailed(403, body).isRetriable)
    }

    @MainActor
    func testChatShowsTheMisalignmentStop() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let model = ChatViewModel(storageService: ConversationStorageService(storageURL: directory), startBackgroundWork: false)
        model.handleError(OpenAIServiceError.requestFailed(403, #"{"error":{"code":"misalignment_policy_violation"}}"#))
        XCTAssertEqual(model.messages.last?.text, OpenAIServiceError.misalignmentMessage)
    }
}

/// OpenResponses Pro (3.1): the entitlement rules, the shared state the share extension reads, the locked 12-hour
/// cache, and a purchase and a refund through StoreKit's test environment with `Config/OpenResponsesPro.storekit`.
@MainActor
final class ProAccessTests: XCTestCase {
    private var suite: UserDefaults!
    private let suiteName = "ProAccessTests"

    override func setUp() {
        super.setUp()
        suite = UserDefaults(suiteName: suiteName)
        suite.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        suite.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testOnlyAnUnrevokedProTransactionUnlocks() {
        XCTAssertFalse(ProAccess.isEntitled([]))
        XCTAssertFalse(ProAccess.isEntitled([.init(productID: "Gunndamental.OpenResponses.other", revoked: false)]))
        XCTAssertFalse(ProAccess.isEntitled([.init(productID: ProAccess.productID, revoked: true)]))
        XCTAssertTrue(ProAccess.isEntitled([.init(productID: ProAccess.productID, revoked: false)]))
    }

    func testRecordedStateAndPendingPaywallRoundTrip() {
        ProAccess.record(unlocked: true, in: suite)
        XCTAssertTrue(suite.bool(forKey: ProAccess.unlockedKey))
        XCTAssertNil(ProAccess.takePendingPaywall(from: suite))
        ProAccess.requestPaywall(.shortcuts, in: suite)
        XCTAssertEqual(ProAccess.takePendingPaywall(from: suite), .shortcuts)
        XCTAssertNil(ProAccess.takePendingPaywall(from: suite), "A request is shown once")
    }

    func testTwelveHourCacheNeedsPro() {
        XCTAssertNil(ProAccess.allowedCacheTTL("12h", unlocked: false), "Without Pro the request uses OpenAI's default")
        XCTAssertEqual(ProAccess.allowedCacheTTL("12h", unlocked: true), "12h")
        XCTAssertEqual(ProAccess.allowedCacheTTL("30m", unlocked: false), "30m")
        XCTAssertNil(ProAccess.allowedCacheTTL(nil, unlocked: true))
    }

    func testLockedMessagesSayHowToUnlock() {
        for feature in ProAccess.Feature.allCases {
            XCTAssertTrue(feature.lockedMessage.hasSuffix(
                "is part of OpenResponses Pro, a one-time purchase. Open OpenResponses and the Pro page will be waiting."),
                feature.rawValue)
            XCTAssertTrue(feature.lockedMessage.hasPrefix(feature.title), feature.rawValue)
        }
    }

    /// 3.3: a locked share sheet or shortcut leaves the feature for the app, which shows the Pro sheet for it once.
    func testALockedFeatureQueuesTheProSheetOnce() {
        XCTAssertNil(ProAccess.takePendingPaywall(from: suite))
        ProAccess.requestPaywall(.shareSheet, in: suite)
        XCTAssertEqual(ProAccess.takePendingPaywall(from: suite), .shareSheet)
        XCTAssertNil(ProAccess.takePendingPaywall(from: suite), "Taken once")
    }

    /// The Pro sheet's copy, as approved for 3.3. The numbers in it are checked against the code they describe.
    func testFeatureCopy() throws {
        #if os(macOS)
        XCTAssertEqual(ProAccess.Feature.shortcuts.detail,
                       "Ask from Siri, Spotlight or the Shortcuts app and get the answer back as text, without opening the app. Works with your saved presets.")
        #else
        XCTAssertEqual(ProAccess.Feature.shortcuts.detail,
                       "Ask from Siri, Spotlight, the Action button or the Shortcuts app and get the answer back as text, without opening the app. Works with your saved presets.")
        #endif
        XCTAssertEqual(ProAccess.Feature.shareSheet.detail,
                       "Send text, links and up to 10 images or files from any app into a new chat. Nothing is sent to OpenAI until you tap Send.")
        XCTAssertEqual(ProAccess.Feature.longCache.detail,
                       "Keep a reused prompt prefix cached for 12 hours instead of 30 minutes. OpenAI charges more to write a 12-hour cache and less each time it's read.")
        XCTAssertEqual(ProAccess.Feature.conversationCost.title, "Conversation cost")
        XCTAssertEqual(ProAccess.Feature.conversationCost.detail,
                       "See what each answer and each conversation cost in dollars, estimated from OpenAI's published prices.")
        for feature in ProAccess.Feature.allCases {
            XCTAssertFalse(feature.detail.contains("\u{2014}"), "No em dash: \(feature.rawValue)")
        }

        // "up to 10 images or files": the share extension's activation rule.
        let plist = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("OpenResponsesShare/Info.plist")
        let root = try XCTUnwrap(NSDictionary(contentsOf: plist) as? [String: Any])
        let ext = try XCTUnwrap(root["NSExtension"] as? [String: Any])
        let attributes = try XCTUnwrap(ext["NSExtensionAttributes"] as? [String: Any])
        let rule = try XCTUnwrap(attributes["NSExtensionActivationRule"] as? [String: Any])
        XCTAssertEqual(rule["NSExtensionActivationSupportsImageWithMaxCount"] as? Int, 10)
        XCTAssertEqual(rule["NSExtensionActivationSupportsFileWithMaxCount"] as? Int, 10)
        XCTAssertEqual(rule["NSExtensionActivationSupportsAttachmentsWithMaxCount"] as? Int, 10)
    }

    /// The Mac has no share extension, so its Pro sheet does not list the share sheet.
    func testTheMacListLeavesOutTheShareSheet() {
        XCTAssertEqual(ProAccess.Feature.list(onMac: true), [.shortcuts, .longCache, .conversationCost])
        XCTAssertEqual(ProAccess.Feature.list(onMac: false), [.shortcuts, .shareSheet, .longCache, .conversationCost])
        XCTAssertEqual(ProAccess.Feature.listed, ProAccess.Feature.list(onMac: false), "The tests run on an iPhone simulator")
    }

    func testPurchaseUnlocksAndRefundLocksAgain() async throws {
        let config = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Config/OpenResponsesPro.storekit")
        let session = try SKTestSession(contentsOf: config)
        session.disableDialogs = true
        session.clearTransactions()
        let store = ProStore.shared
        let before = ProAccess.isUnlocked
        defer { session.clearTransactions(); ProAccess.record(unlocked: before) }

        let products = try await Product.products(for: [ProAccess.productID])
        let product = try XCTUnwrap(products.first)
        XCTAssertEqual(product.type, .nonConsumable)
        XCTAssertEqual(product.displayName, "OpenResponses Pro")

        await store.refresh()
        XCTAssertFalse(store.isPro)
        XCTAssertFalse(ProAccess.isUnlocked, "The locked state is recorded for the share extension")

        let transaction = try await session.buyProduct(identifier: ProAccess.productID)
        // StoreKit can deliver the entitlement a moment after buyProduct returns.
        // Up to 30 s: on a freshly booted simulator the purchase took longer than 2 s to reach currentEntitlements,
        // and on the GitHub runner the whole test took 9.1 s (run 45247482978), too close to the old 10 s limit.
        for _ in 0..<300 where !store.isPro {
            await store.refresh()
            if !store.isPro { try await Task.sleep(nanoseconds: 100_000_000) }
        }
        if !store.isPro {
            var seen: [String] = []
            for await result in Transaction.currentEntitlements {
                switch result {
                case .verified(let t): seen.append("verified \(t.productID) revoked=\(t.revocationDate != nil)")
                case .unverified(let t, let error): seen.append("unverified \(t.productID): \(error)")
                }
            }
            let latest = await Transaction.latest(for: ProAccess.productID)
            // No record at all, not even in StoreKit's own Transaction.latest, means the test host can't see the
            // StoreKit test environment, not that ProStore misread it. Two causes, both reproduced 2026-11-23:
            // the app was built with CODE_SIGNING_ALLOWED=NO (fails every time; CI run 45094038015), or this is
            // the first run on a newly created simulator (the same ad hoc build missed on a new simulator and
            // passed on its next two runs; CI run 45243865014 skipped here). CI signs ad hoc, runs this test once
            // to warm the simulator up, then sets TEST_RUNNER_REQUIRE_STOREKIT=1 so a miss fails the run.
            if seen.isEmpty, latest == nil {
                let why = "StoreKit testing sees no transactions in this test host: build it signed (ad hoc is enough), and on a new simulator run the test once first"
                if ProcessInfo.processInfo.environment["REQUIRE_STOREKIT"] == "1" {
                    XCTFail(why)
                    return
                }
                throw XCTSkip(why)
            }
            XCTFail("No Pro entitlement after buying \(transaction.productID): currentEntitlements=\(seen), latest=\(String(describing: latest))")
        }
        XCTAssertTrue(store.isPro)
        XCTAssertTrue(ProAccess.isUnlocked, "The unlocked state is recorded for the share extension")
        let checked = await ProStore.checkUnlocked()
        XCTAssertTrue(checked)

        try session.refundTransaction(identifier: UInt(transaction.id))
        // As with the purchase, the refund reaches currentEntitlements a moment later. Up to 30 s: inside the full
        // suite an ad hoc signed run once still showed the refunded purchase after 10 s (2026-11-23).
        for _ in 0..<300 where store.isPro {
            await store.refresh()
            if store.isPro { try await Task.sleep(nanoseconds: 100_000_000) }
        }
        XCTAssertFalse(store.isPro, "A refunded purchase leaves the current entitlements")
        XCTAssertFalse(ProAccess.isUnlocked)
    }
}

// MARK: - 3.3: Pro's one line in the chat (ProTipService) and purchases started on the App Store (ProStore, PurchaseIntent).
// Moved here from a new ProPromotionTests.swift: the test target lists its files in project.pbxproj, so a new file would not be compiled.

@MainActor
final class ProTipServiceTests: XCTestCase {
    private let suiteName = "ProTipServiceTests"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func show(_ clean: Int, shown: Bool = false, pro: Bool = false, rating: Bool = false, testing: Bool = false) -> Bool {
        ProTipService.shouldShow(cleanAnswers: clean, alreadyShown: shown, isPro: pro, ratingPending: rating, isTesting: testing)
    }

    func testShowsOnTheThirdCleanAnswer() {
        XCTAssertEqual(ProTipService.minimumCleanAnswers, 3)
        XCTAssertFalse(show(1))
        XCTAssertFalse(show(2))
        XCTAssertTrue(show(3))
        XCTAssertTrue(show(7), "A later clean answer still shows it if it never showed")
    }

    func testNeverTwice_neverWithPro_neverWithTheRatingAsk_neverUnderTests() {
        XCTAssertFalse(show(3, shown: true))
        XCTAssertFalse(show(3, pro: true))
        XCTAssertFalse(show(3, rating: true))
        XCTAssertFalse(show(3, testing: true))
    }

    func testTheLineNamesProAndThePrice() {
        XCTAssertEqual(ProTipService.text(price: "$4.99"),
                       "Ask from Siri or the Action button, or share into a chat from any app. That's OpenResponses Pro, $4.99 once.")
        XCTAssertEqual(ProTipService.text(price: nil),
                       "Ask from Siri or the Action button, or share into a chat from any app. That's OpenResponses Pro, a one-time purchase.")
    }

    /// Only clean answers count; the third shows it, it is marked shown at once, and it never comes back.
    func testCountsCleanAnswers_showsOnce_andRemembers() {
        let tip = ProTipService(defaults: defaults, isTesting: false)
        let answer = ChatMessage(role: .assistant, text: "Paris.")
        let failed = ToolExecutionTimeline(toolType: "function_call", toolName: "browserRead", status: .failed)
        tip.noteTurnEnded(lastMessage: answer, exploreDemo: false, isPro: false, ratingPending: false)
        tip.noteTurnEnded(lastMessage: ChatMessage(role: .assistant, text: "No.", toolTimeline: [failed]), exploreDemo: false, isPro: false, ratingPending: false)
        tip.noteTurnEnded(lastMessage: ChatMessage(role: .system, text: "Error"), exploreDemo: false, isPro: false, ratingPending: false)
        tip.noteTurnEnded(lastMessage: answer, exploreDemo: true, isPro: false, ratingPending: false)
        tip.noteTurnEnded(lastMessage: answer, exploreDemo: false, isPro: false, ratingPending: false)
        XCTAssertEqual(defaults.integer(forKey: "proTip.cleanAnswers"), 2)
        XCTAssertFalse(tip.isVisible)

        tip.noteTurnEnded(lastMessage: answer, exploreDemo: false, isPro: false, ratingPending: true)
        XCTAssertFalse(tip.isVisible, "Not on the answer that asks for a rating")
        tip.noteTurnEnded(lastMessage: answer, exploreDemo: false, isPro: false, ratingPending: false)
        XCTAssertTrue(tip.isVisible)
        XCTAssertTrue(tip.wasShown, "Marked shown the moment it appears")

        tip.dismiss()
        XCTAssertFalse(tip.isVisible)
        tip.noteTurnEnded(lastMessage: answer, exploreDemo: false, isPro: false, ratingPending: false)
        XCTAssertFalse(tip.isVisible, "Never again")
        XCTAssertTrue(ProTipService(defaults: defaults, isTesting: false).wasShown, "Remembered across launches")
    }

    func testTheAppsOwnInstanceNeverShowsUnderTests() {
        let tip = ProTipService(defaults: defaults)
        for _ in 0..<5 {
            tip.noteTurnEnded(lastMessage: ChatMessage(role: .assistant, text: "Paris."), exploreDemo: false, isPro: false, ratingPending: false)
        }
        XCTAssertFalse(tip.isVisible)
    }
}

@MainActor
final class ProPurchaseIntentTests: XCTestCase {
    func testWhatAnAppStorePurchaseDoes() {
        let id = ProAccess.productID
        XCTAssertEqual(ProStore.action(forIntent: "Gunndamental.OpenResponses.other", isPro: false, onboardingDone: true), .ignore)
        XCTAssertEqual(ProStore.action(forIntent: id, isPro: true, onboardingDone: true), .alreadyUnlocked)
        XCTAssertEqual(ProStore.action(forIntent: id, isPro: true, onboardingDone: false), .alreadyUnlocked)
        XCTAssertEqual(ProStore.action(forIntent: id, isPro: false, onboardingDone: false), .hold)
        XCTAssertEqual(ProStore.action(forIntent: id, isPro: false, onboardingDone: true), .purchase)
    }

    /// A purchase started on the App Store during onboarding waits, completes when onboarding ends, shows the Pro
    /// sheet, and a second one on an unlocked account charges nothing.
    func testAHeldAppStorePurchaseCompletesAfterOnboarding_andIsNotChargedTwice() async throws {
        let config = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Config/OpenResponsesPro.storekit")
        let session = try SKTestSession(contentsOf: config)
        session.disableDialogs = true
        session.clearTransactions()
        let store = ProStore.shared
        let before = ProAccess.isUnlocked
        let appStorePurchase = store.completePurchase
        // The App Store's confirmation sheet can't be confirmed in a test host (the real call never returned), so
        // the purchase goes through the StoreKit test session and each call is counted.
        var purchases = 0
        store.completePurchase = { _ in
            purchases += 1
            _ = try await session.buyProduct(identifier: ProAccess.productID)
            return .pending
        }
        defer {
            session.clearTransactions()
            ProAccess.record(unlocked: before)
            store.completePurchase = appStorePurchase
            store.paywall = nil
            store.message = nil
        }

        let products = try await Product.products(for: [ProAccess.productID])
        let product = try XCTUnwrap(products.first)
        await store.refresh()
        XCTAssertFalse(store.isPro)

        await store.receive(product, onboardingDone: false)
        XCTAssertEqual(store.heldPurchase?.id, ProAccess.productID)
        XCTAssertNil(store.paywall)
        XCTAssertFalse(store.isPro)

        XCTAssertEqual(purchases, 0, "Nothing is bought while onboarding is open")

        await store.resumeHeldPurchase()
        XCTAssertNil(store.heldPurchase)
        XCTAssertEqual(purchases, 1)
        for _ in 0..<300 where !store.isPro {
            await store.refresh()
            if !store.isPro { try await Task.sleep(nanoseconds: 100_000_000) }
        }
        // Same cause and remedy as ProAccessTests.testPurchaseUnlocksAndRefundLocksAgain.
        if !store.isPro, await Transaction.latest(for: ProAccess.productID) == nil {
            let why = "StoreKit testing sees no transactions in this test host: build it signed (ad hoc is enough), and on a new simulator run the test once first"
            if ProcessInfo.processInfo.environment["REQUIRE_STOREKIT"] == "1" { XCTFail(why); return }
            throw XCTSkip(why)
        }
        XCTAssertTrue(store.isPro)
        XCTAssertEqual(store.paywall, .shortcuts, "The Pro sheet shows the result")
        let bought = session.allTransactions().filter { $0.productIdentifier == ProAccess.productID }.count

        store.paywall = nil
        await store.receive(product, onboardingDone: true)
        XCTAssertEqual(store.paywall, .shortcuts)
        XCTAssertEqual(store.message, "OpenResponses Pro is already unlocked on this Apple Account, so nothing was charged.")
        XCTAssertEqual(purchases, 1, "No second purchase call")
        XCTAssertEqual(session.allTransactions().filter { $0.productIdentifier == ProAccess.productID }.count, bought,
                       "No second purchase")
    }
}

// MARK: - 3.3: Pro extras. Conversation cost (ModelPricing) and the Get Last Answer shortcut.

@MainActor
final class ProExtrasTests: XCTestCase {
    private func answer(_ text: String?, usage: TokenUsage? = nil) -> ChatMessage {
        ChatMessage(id: UUID(), role: .assistant, text: text, tokenUsage: usage)
    }

    /// Prices are per one million tokens, so one million of each kind costs the page's figure.
    func testInputAndOutputAtThePublishedRates() throws {
        let cost = try XCTUnwrap(ModelPricing.cost(model: "gpt-6.2-sol", input: 1_000, output: 500))
        XCTAssertEqual(cost, (1_000 * 2.00 + 500 * 10.00) / 1_000_000, accuracy: 1e-12)
        XCTAssertEqual(try XCTUnwrap(ModelPricing.cost(model: "gpt-4o-mini", input: 200_000, output: 100_000)),
                       0.03 + 0.06, accuracy: 1e-12)
    }

    /// input_tokens includes cached and written tokens: ordinary input is what is left. The guide's own example
    /// (12,000 input, 4,000 cached, 3,000 written for 30 minutes, 4,000 for 12 hours) at gpt-6.1-terra's rates,
    /// where input is $1, cached $0.05, a 30-minute write $1.25 and a 12-hour write $2.50.
    func testCachedAndWrittenTokens() throws {
        let cost = try XCTUnwrap(ModelPricing.cost(
            model: "gpt-6.1-terra", input: 12_000, cachedInput: 4_000, cacheWrite: 7_000, cacheWrite12h: 4_000, output: 0))
        XCTAssertEqual(cost, (1_000 * 1.00 + 4_000 * 0.05 + 3_000 * 1.25 + 4_000 * 2.50) / 1_000_000, accuracy: 1e-12)

        // Cached input alone: 900 of 1,000 input tokens read from the cache.
        let cached = try XCTUnwrap(ModelPricing.cost(model: "gpt-6.2-sol", input: 1_000, cachedInput: 900, output: 100))
        XCTAssertEqual(cached, (100 * 2.00 + 900 * 0.10 + 100 * 10.00) / 1_000_000, accuracy: 1e-12)

        // A model with no cached price on the page counts cached tokens at its input price.
        let pro = try XCTUnwrap(ModelPricing.cost(model: "gpt-5.2-pro", input: 1_000, cachedInput: 400, output: 0))
        XCTAssertEqual(pro, 1_000 * 21.00 / 1_000_000, accuracy: 1e-12)
    }

    func testLongContextRatesAboveTheThreshold() throws {
        let short = try XCTUnwrap(ModelPricing.cost(model: "gpt-6.2-sol", input: 272_000, output: 1_000))
        XCTAssertEqual(short, (272_000 * 2.00 + 1_000 * 10.00) / 1_000_000, accuracy: 1e-9)
        let long = try XCTUnwrap(ModelPricing.cost(model: "gpt-6.2-sol", input: 272_001, output: 1_000))
        XCTAssertEqual(long, (272_001 * 4.00 + 1_000 * 15.00) / 1_000_000, accuracy: 1e-9)
    }

    func testAnUnknownModelHasNoCost() {
        XCTAssertNil(ModelPricing.cost(model: "gpt-9-nova", input: 1_000, output: 1_000))
        XCTAssertNil(ModelPricing.cost(model: nil, input: 1_000, output: 1_000))
        XCTAssertNil(ModelPricing.cost(model: "", input: 1_000, output: 1_000))
        XCTAssertNil(ModelPricing.price(for: "gpt-5.4-mini-preview"), "No guessing from a similar name")
        XCTAssertNil(ModelPricing.cost(of: nil))
        XCTAssertNil(ModelPricing.cost(of: TokenUsage(estimatedOutput: nil, input: 10, output: 10, total: 20)),
                     "Saved before 3.3: no model recorded")
        XCTAssertNil(ModelPricing.cost(of: TokenUsage(estimatedOutput: 40, input: nil, output: nil, total: nil, model: "gpt-6.2-sol")),
                     "Still streaming: no final counts")
    }

    /// A response names a dated snapshot; it is priced as its model.
    func testASnapshotNameIsPricedAsItsModel() {
        XCTAssertEqual(ModelPricing.price(for: "gpt-6.2-sol-2026-11-17"), ModelPricing.price(for: "gpt-6.2-sol"))
        XCTAssertNotNil(ModelPricing.price(for: "GPT-6.3-Astra"))
    }

    /// Every model the built-in catalog offers has a price, so a new catalog model without one fails here.
    func testEveryCatalogModelHasAPrice() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("OpenResponses/Resources/ModelCatalog/ModelCatalog.json")
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
        let current = try XCTUnwrap(root["current"] as? [[String: Any]]).compactMap { $0["id"] as? String }
        let earlier = try XCTUnwrap(root["earlier"] as? [String])
        XCTAssertFalse(current.isEmpty)
        for model in current + earlier {
            XCTAssertNotNil(ModelPricing.price(for: model), "No price for \(model)")
        }
    }

    func testUsageSavedBefore33StillDecodes_andTheModelRoundTrips() throws {
        let old = try JSONDecoder().decode(TokenUsage.self, from: Data(#"{"input":10,"output":5,"total":15}"#.utf8))
        XCTAssertNil(old.model)
        XCTAssertNil(old.cacheWrite12h)
        var usage = TokenUsage(estimatedOutput: nil, input: 1_000, output: 500, total: 1_500)
        usage.model = "gpt-6.2-sol"
        let back = try JSONDecoder().decode(TokenUsage.self, from: JSONEncoder().encode(usage))
        XCTAssertEqual(back.model, "gpt-6.2-sol")
        XCTAssertEqual(try XCTUnwrap(ModelPricing.cost(of: back)), 0.007, accuracy: 1e-12)
    }

    /// The API's usage object, with writes split by lifetime, decodes into what the cost needs.
    func testCacheWriteDetailsDecode() throws {
        let json = #"{"input_tokens":12000,"output_tokens":0,"total_tokens":12000,"input_tokens_details":{"cached_tokens":4000,"cache_write_tokens":7000,"cache_write_tokens_details":{"ttl_30m_tokens":3000,"ttl_12h_tokens":4000}}}"#
        let usage = try JSONDecoder().decode(StreamingUsage.self, from: Data(json.utf8))
        XCTAssertEqual(usage.inputTokenDetails?.cacheWriteTokens, 7_000)
        XCTAssertEqual(usage.inputTokenDetails?.cacheWriteDetails?.ttl12hTokens, 4_000)
        XCTAssertEqual(usage.inputTokenDetails?.cacheWriteDetails?.ttl30mTokens, 3_000)
    }

    func testConversationTotal_countsOnlyPricedAnswers() throws {
        let priced = TokenUsage(estimatedOutput: nil, input: 1_000, output: 500, total: 1_500, model: "gpt-6.2-sol")
        let unknown = TokenUsage(estimatedOutput: nil, input: 1_000, output: 500, total: 1_500, model: "gpt-9-nova")
        let messages = [
            ChatMessage(id: UUID(), role: .user, text: "Hi"),
            answer("One", usage: priced), answer("Two", usage: priced), answer("Three", usage: unknown),
            answer("Streaming", usage: TokenUsage(estimatedOutput: 12, input: nil, output: nil, total: nil)),
        ]
        let total = try XCTUnwrap(ModelPricing.conversationCost(messages))
        XCTAssertEqual(total.dollars, 0.014, accuracy: 1e-12)
        XCTAssertEqual(total.priced, 2)
        XCTAssertEqual(total.answers, 3)
        XCTAssertEqual(total.text, "$0.0140 for 2 of 3 answers")
        XCTAssertEqual(try XCTUnwrap(ModelPricing.conversationCost([answer("One", usage: priced)])).text, "$0.0070")
        XCTAssertNil(ModelPricing.conversationCost([answer("Three", usage: unknown)]), "Nothing to show")
        XCTAssertNil(ModelPricing.conversationCost([]))
    }

    func testFormat() {
        XCTAssertEqual(ModelPricing.format(0.0123), "$0.0123")
        XCTAssertEqual(ModelPricing.format(1.239), "$1.24")
        XCTAssertEqual(ModelPricing.format(0.00001), "under $0.0001")
        XCTAssertEqual(ModelPricing.format(0), "$0.0000")
        XCTAssertFalse(ModelPricing.footnote.contains("\u{2014}"))
    }

    // MARK: Shortcuts

    func testLastAnswerComesFromTheNewestConversationThatHasOne() {
        func conversation(_ messages: [ChatMessage], modified: TimeInterval) -> Conversation {
            var made = Conversation.new(storePreference: false)
            made.messages = messages
            made.lastModified = Date(timeIntervalSince1970: modified)
            return made
        }
        let older = conversation([answer("Older answer")], modified: 100)
        let newer = conversation([ChatMessage(id: UUID(), role: .user, text: "Q"), answer("First"), answer(" Newest answer \n"),
                                  ChatMessage(id: UUID(), role: .user, text: "Unanswered"), answer("")], modified: 200)
        let empty = conversation([ChatMessage(id: UUID(), role: .user, text: "Only a question")], modified: 300)
        XCTAssertEqual(ShortcutAsk.lastAnswer(in: [older, newer, empty]), "Newest answer")
        XCTAssertEqual(ShortcutAsk.lastAnswer(in: [older]), "Older answer")
        XCTAssertNil(ShortcutAsk.lastAnswer(in: [empty]))
        XCTAssertNil(ShortcutAsk.lastAnswer(in: []))
    }
}
