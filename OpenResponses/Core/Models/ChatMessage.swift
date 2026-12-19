import Foundation
import SwiftUI

/// Represents a single entry in the assistant's reasoning transcript.
struct ReasoningTrace: Codable, Equatable, Identifiable {
    let id: UUID
    let text: String
    let level: Int?
    let isSummary: Bool
    let createdAt: Date

    init(id: UUID = UUID(), text: String, level: Int? = nil, isSummary: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.text = text
        self.level = level
        self.isSummary = isSummary
        self.createdAt = createdAt
    }
}

/// Represents an event in the execution timeline of a tool (e.g. computer use, web search, function).
struct ToolExecutionTimeline: Codable, Equatable, Identifiable {
    enum Status: String, Codable, Equatable {
        case queued
        case running
        case awaitingApproval
        case completed
        case failed
        case cancelled
    }
    
    let id: String
    let responseId: String?
    let messageId: String?
    let toolType: String
    let toolName: String
    var status: Status
    var compactSummary: String?
    var rawArguments: String?
    var rawOutputPreview: String?
    var screenshotThumbnail: Data?
    let startedAt: Date
    var completedAt: Date?

    /// The name a row shows.  A hosted tool's item has no name of its own, so its row is named after the tool as
    /// Settings names it ("Code Interpreter"), not after the API's item type: "code_interpreter_call" on the streaming
    /// path, or "Image Generation Call" with an agent suffix from ManagedResponsePresentation.
    var displayName: String {
        let names = ["code_interpreter_call": "Code Interpreter", "web_search_call": "Web Search",
                     "file_search_call": "File Search", "image_generation_call": "Image Generation"]
        guard let name = names[toolType] else { return toolName }
        if toolName == toolType { return name }
        let generated = toolType.replacingOccurrences(of: "_", with: " ").capitalized
        return toolName.hasPrefix(generated) ? name + toolName.dropFirst(generated.count) : toolName
    }

    init(
        id: String = UUID().uuidString,
        responseId: String? = nil,
        messageId: String? = nil,
        toolType: String,
        toolName: String,
        status: Status = .queued,
        compactSummary: String? = nil,
        rawArguments: String? = nil,
        rawOutputPreview: String? = nil,
        screenshotThumbnail: Data? = nil,
        startedAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.responseId = responseId
        self.messageId = messageId
        self.toolType = toolType
        self.toolName = toolName
        self.status = status
        self.compactSummary = compactSummary
        self.rawArguments = rawArguments
        self.rawOutputPreview = rawOutputPreview
        self.screenshotThumbnail = screenshotThumbnail
        self.startedAt = startedAt
        self.completedAt = completedAt
    }
}

/// Represents a single message in the chat (user, assistant, or system/error).
nonisolated struct ChatMessage: Identifiable, Codable {
    enum Role: String, Codable {
        case user
        case assistant
        case system  // Used for errors or system notices
    }
    let id: UUID
    let role: Role
    var text: String?
    var images: [UIImage]? {
        didSet { imageEncodingCache = MessageImageEncodingCache() }
    }
    private var imageEncodingCache = MessageImageEncodingCache()  // Any images associated with the message (for assistant outputs)
    var audioData: [Data]?  // Any audio data associated with the message
    var webURLs: [URL]?     // URLs to render as embedded web content
    var webContentURL: [URL]? // Detected URLs in the message content
    var toolsUsed: [String]? // Track which tools were actually used in this message
    /// Live and final token usage for this message (assistant messages only)
    var tokenUsage: TokenUsage?
    /// Code interpreter artifacts (files, logs, data outputs)
    var artifacts: [CodeInterpreterArtifact]?
    /// The artifacts the bubble lists under Generated Files.  `appendArtifact` also puts an image artifact's picture in
    /// `images`, which the bubble draws above the list and which is the copy saved with the conversation (an artifact's
    /// picture isn't saved).  So an image artifact isn't listed while `images` holds that very picture (one chart, not
    /// two), and a browser screenshot that replaces `images` brings it back to the list.  A saved one that came back
    /// without its picture isn't listed beside the message's pictures.  One that failed to load stays, with its error.
    @MainActor var listedArtifacts: [CodeInterpreterArtifact] {
        let all = artifacts ?? []
        let shown = images ?? []
        return all.filter { artifact in
            switch artifact.content {
            case .image(let picture): return !shown.contains { $0 === picture }
            case .error(let message): return shown.isEmpty || !(artifact.artifactType == .image && message == ArtifactContent.notLoaded)
            default: return true
            }
        }
    }
    /// MCP approval requests pending user decision
    var mcpApprovalRequests: [MCPApprovalRequest]?
    /// Reasoning trace emitted by reasoning models (e.g., GPT-5)
    var reasoning: [ReasoningTrace]?
    /// Timeline of tools executed during this message
    var toolTimeline: [ToolExecutionTimeline]?

    enum CodingKeys: String, CodingKey {
        case id, role, text, images, audioData, webURLs, webContentURL, toolsUsed, tokenUsage, artifacts, mcpApprovalRequests, reasoning, toolTimeline
    }

    init(
        id: UUID = UUID(),
        role: Role,
        text: String?,
        images: [UIImage]? = nil,
        audioData: [Data]? = nil,
        webURLs: [URL]? = nil,
        webContentURL: [URL]? = nil,
        toolsUsed: [String]? = nil,
        tokenUsage: TokenUsage? = nil,
        artifacts: [CodeInterpreterArtifact]? = nil,
        mcpApprovalRequests: [MCPApprovalRequest]? = nil,
        reasoning: [ReasoningTrace]? = nil,
        toolTimeline: [ToolExecutionTimeline]? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.images = images
        self.audioData = audioData
        self.webURLs = webURLs
        self.webContentURL = webContentURL
        self.toolsUsed = toolsUsed
        self.tokenUsage = tokenUsage
        self.artifacts = artifacts
        self.mcpApprovalRequests = mcpApprovalRequests
        self.reasoning = reasoning
        self.toolTimeline = toolTimeline
    }

    // MARK: - Codable Conformance

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        role = try container.decode(Role.self, forKey: .role)
        text = try container.decodeIfPresent(String.self, forKey: .text)

        if let imageData = try container.decodeIfPresent([Data].self, forKey: .images) {
            images = imageData.compactMap { UIImage(data: $0) }
        } else {
            images = nil
        }
        
        audioData = try container.decodeIfPresent([Data].self, forKey: .audioData)

        if let urlStrings = try container.decodeIfPresent([String].self, forKey: .webURLs) {
            webURLs = urlStrings.compactMap { URL(string: $0) }
        } else {
            webURLs = nil
        }

        if let webContentURLStrings = try container.decodeIfPresent([String].self, forKey: .webContentURL) {
            webContentURL = webContentURLStrings.compactMap { URL(string: $0) }
        } else {
            webContentURL = nil
        }

        toolsUsed = try container.decodeIfPresent([String].self, forKey: .toolsUsed)
        tokenUsage = try container.decodeIfPresent(TokenUsage.self, forKey: .tokenUsage)
        artifacts = try container.decodeIfPresent([CodeInterpreterArtifact].self, forKey: .artifacts)
        mcpApprovalRequests = try container.decodeIfPresent([MCPApprovalRequest].self, forKey: .mcpApprovalRequests)
        reasoning = try container.decodeIfPresent([ReasoningTrace].self, forKey: .reasoning)
        toolTimeline = try container.decodeIfPresent([ToolExecutionTimeline].self, forKey: .toolTimeline)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(role, forKey: .role)
        try container.encodeIfPresent(text, forKey: .text)

        if let images = images {
            try container.encode(imageEncodingCache.data(for: images), forKey: .images)
        }
        
        try container.encodeIfPresent(audioData, forKey: .audioData)

        if let webURLs = webURLs {
            let urlStrings = webURLs.map { $0.absoluteString }
            try container.encode(urlStrings, forKey: .webURLs)
        }

        if let webContentURL = webContentURL {
            let webContentURLStrings = webContentURL.map { $0.absoluteString }
            try container.encode(webContentURLStrings, forKey: .webContentURL)
        }

        try container.encodeIfPresent(toolsUsed, forKey: .toolsUsed)
        try container.encodeIfPresent(tokenUsage, forKey: .tokenUsage)
        try container.encodeIfPresent(artifacts, forKey: .artifacts)
        try container.encodeIfPresent(mcpApprovalRequests, forKey: .mcpApprovalRequests)
        try container.encodeIfPresent(reasoning, forKey: .reasoning)
        try container.encodeIfPresent(toolTimeline, forKey: .toolTimeline)
    }
}

/// Captures live estimates and final token usage for a message
struct TokenUsage: Codable {
    /// During streaming: estimated output tokens based on received text
    var estimatedOutput: Int?
    /// Final prompt/input tokens reported by API
    var input: Int?
    /// Input tokens served from the prompt cache
    var cachedInput: Int? = nil
    /// Input tokens written to the prompt cache
    var cacheWrite: Int? = nil
    /// Final completion/output tokens reported by API
    var output: Int?
    /// Final total tokens reported by API
    var total: Int?
    /// The part of `cacheWrite` written with the 12-hour lifetime, billed at twice the 30-minute write rate
    /// (`input_tokens_details.cache_write_tokens_details.ttl_12h_tokens`). 3.3, for `ModelPricing`.
    var cacheWrite12h: Int? = nil
    /// The model that answered, as the response names it (3.3). `ModelPricing` needs it to turn the counts into
    /// dollars; an answer saved before 3.3 has none and shows no cost. Optional, so saved conversations decode.
    var model: String? = nil
}

/// Codable models for decoding OpenAI /v1/responses API JSON.
struct OpenAIResponse: Decodable {
    let id: String               // The response ID (used for continuity in follow-ups)
    let object: String?          // Response object type
    let created: Int?            // Unix timestamp
    let model: String?           // Model used
    let output: [OutputItem]     // List of output items returned by the model (messages, tool outputs, etc.)
    let usage: UsageInfo?        // Token usage information
    let status: String?          // Response status
    let background: Bool?        // Whether the response is running in background mode
    let error: OpenAIResponseError?
    let incompleteDetails: OpenAIResponseIncompleteDetails?

    enum CodingKeys: String, CodingKey {
        case id
        case object
        case created = "created_at"
        case model
        case output
        case usage
        case status
        case background
        case error
        case incompleteDetails = "incomplete_details"
    }
}

struct OpenAIResponseError: Decodable {
    let code: String?
    let message: String?
}

struct OpenAIResponseIncompleteDetails: Decodable {
    let reason: String?
}

struct OutputItem: Decodable {
    let id: String
    let type: String              // Type of output (e.g., "message", "reasoning", "tool_call", "image", etc.)
    let summary: [SummaryItem]?   // Chain-of-thought summary items (if reasoning summary was requested)
    let content: [ContentItem]?   // Content items (text segments, images, etc.) for this output

    // Fields for function/tool calls
    let name: String?
    let arguments: String? // JSON string
    let callId: String?

    // Field for computer_call items - direct action object
    let action: [String: AnyCodable]?
    /// GA computer-use action batches returned by GPT-5.4
    let actions: [[String: AnyCodable]]?

    /// Safety checks that need to be acknowledged before proceeding
    let pendingSafetyChecks: [SafetyCheck]?

    enum CodingKeys: String, CodingKey {
        case id, type, summary, content, name, arguments, action, actions
        case callId = "call_id"
        case pendingSafetyChecks = "pending_safety_checks"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        summary = try container.decodeIfPresent([SummaryItem].self, forKey: .summary)
        content = try container.decodeIfPresent([ContentItem].self, forKey: .content)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        arguments = try container.decodeStringOrJSONStringIfPresent(forKey: .arguments)
        callId = try container.decodeIfPresent(String.self, forKey: .callId)
        action = try container.decodeIfPresent([String: AnyCodable].self, forKey: .action)
        actions = try container.decodeIfPresent([[String: AnyCodable]].self, forKey: .actions)
        pendingSafetyChecks = try container.decodeIfPresent([SafetyCheck].self, forKey: .pendingSafetyChecks)
    }

    init(
        id: String,
        type: String,
        summary: [SummaryItem]? = nil,
        content: [ContentItem]? = nil,
        name: String? = nil,
        arguments: String? = nil,
        callId: String? = nil,
        action: [String: AnyCodable]? = nil,
        actions: [[String: AnyCodable]]? = nil,
        pendingSafetyChecks: [SafetyCheck]? = nil
    ) {
        self.id = id
        self.type = type
        self.summary = summary
        self.content = content
        self.name = name
        self.arguments = arguments
        self.callId = callId
        self.action = action
        self.actions = actions
        self.pendingSafetyChecks = pendingSafetyChecks
    }
}

extension OutputItem {
    init(streamingItem: StreamingItem) {
        self.id = streamingItem.id
        self.type = streamingItem.type
        self.summary = nil
        self.content = nil
        self.name = streamingItem.name
        self.arguments = streamingItem.arguments
        self.callId = streamingItem.callId
        self.action = streamingItem.action
        self.actions = streamingItem.actions
        self.pendingSafetyChecks = streamingItem.pendingSafetyChecks
    }
}

struct SummaryItem: Decodable {
    let type: String              // Summary type (e.g., "summary_text")
    let text: String
}

struct ContentItem: Codable {
    let type: String              // Content type (e.g., "text", "image_file", "image_url")
    let text: String?             // Text content (present if type is text or similar)
    let imageURL: ImageURLContent?    // Image URL content (if type is "image_url")
    let imageFile: ImageFileContent?  // Image file content (if type is "image_file")

    enum CodingKeys: String, CodingKey {
        case type, text
        case imageURL = "image_url"
        case imageFile = "image_file"
    }
}

/// Nested object for image URL content in API response.
struct ImageURLContent: Codable {
    let url: String
}

/// Nested object for image file content in API response.
struct ImageFileContent: Codable {
    let file_id: String
}

/// Prompt-cache details nested inside Responses API usage.
struct InputTokenDetails: Decodable {
    let cachedTokens: Int?
    let cacheWriteTokens: Int?
    /// Writes by lifetime; the two counts sum to `cacheWriteTokens` (prompt caching guide, read 2026-12-19).
    var cacheWriteDetails: CacheWriteDetails? = nil

    struct CacheWriteDetails: Decodable {
        let ttl30mTokens: Int?
        let ttl12hTokens: Int?

        enum CodingKeys: String, CodingKey {
            case ttl30mTokens = "ttl_30m_tokens"
            case ttl12hTokens = "ttl_12h_tokens"
        }
    }

    enum CodingKeys: String, CodingKey {
        case cachedTokens = "cached_tokens"
        case cacheWriteTokens = "cache_write_tokens"
        case cacheWriteDetails = "cache_write_tokens_details"
    }
}

/// Token usage information from the API response
struct UsageInfo: Decodable {
    let promptTokens: Int?
    let completionTokens: Int?
    let totalTokens: Int?
    let inputTokenDetails: InputTokenDetails?

    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case inputTokenDetails = "input_tokens_details"
        case promptTokenDetails = "prompt_tokens_details"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        promptTokens =
            try container.decodeIfPresent(Int.self, forKey: .inputTokens)
            ?? container.decodeIfPresent(Int.self, forKey: .promptTokens)
        completionTokens =
            try container.decodeIfPresent(Int.self, forKey: .outputTokens)
            ?? container.decodeIfPresent(Int.self, forKey: .completionTokens)
        totalTokens = try container.decodeIfPresent(Int.self, forKey: .totalTokens)
        inputTokenDetails =
            try container.decodeIfPresent(InputTokenDetails.self, forKey: .inputTokenDetails)
            ?? container.decodeIfPresent(InputTokenDetails.self, forKey: .promptTokenDetails)
    }
}

// MARK: - File Management Models

/// Represents a file uploaded to OpenAI
struct OpenAIFile: Decodable, Identifiable {
    let id: String
    let object: String // "file"
    let bytes: Int
    let createdAt: Int
    let filename: String
    let purpose: String

    enum CodingKeys: String, CodingKey {
        case id, object, bytes, filename, purpose
        case createdAt = "created_at"
    }
}

/// Response when listing files
struct FileListResponse: Decodable {
    let object: String // "list"
    let data: [OpenAIFile]
}

// MARK: - Vector Store Models

/// Represents a vector store
struct VectorStore: Decodable, Identifiable {
    let id: String
    let object: String // "vector_store"
    let createdAt: Int
    let name: String?
    let usageBytes: Int
    let fileCounts: FileCounts
    let status: String
    let expiresAfter: ExpiresAfter?
    let expiresAt: Int?
    let lastActiveAt: Int?
    let metadata: [String: String]?

    enum CodingKeys: String, CodingKey {
        case id, object, name, status, metadata
        case createdAt = "created_at"
        case usageBytes = "usage_bytes"
        case fileCounts = "file_counts"
        case expiresAfter = "expires_after"
        case expiresAt = "expires_at"
        case lastActiveAt = "last_active_at"
    }
}

/// File counts in a vector store
struct FileCounts: Decodable {
    let inProgress: Int
    let completed: Int
    let failed: Int
    let cancelled: Int
    let total: Int

    enum CodingKeys: String, CodingKey {
        case total, completed, failed, cancelled
        case inProgress = "in_progress"
    }
}

/// Expiration settings for vector store
struct ExpiresAfter: Decodable {
    let anchor: String
    let days: Int
}

/// Response when listing vector stores
struct VectorStoreListResponse: Decodable {
    let object: String // "list"
    let data: [VectorStore]
    let hasMore: Bool
    let firstId: String?
    let lastId: String?

    enum CodingKeys: String, CodingKey {
        case object, data
        case hasMore = "has_more"
        case firstId = "first_id"
        case lastId = "last_id"
    }
}

/// Chunking strategy for vector store files
struct ChunkingStrategy: Codable {
    let type: String // "auto" or "static"
    let `static`: StaticChunkingStrategy?

    struct StaticChunkingStrategy: Codable {
        let maxChunkSizeTokens: Int // 100-4096
        let chunkOverlapTokens: Int // 0 to maxChunkSizeTokens/2

        enum CodingKeys: String, CodingKey {
            case maxChunkSizeTokens = "max_chunk_size_tokens"
            case chunkOverlapTokens = "chunk_overlap_tokens"
        }
    }

    static var auto: ChunkingStrategy {
        ChunkingStrategy(type: "auto", static: nil)
    }

    static func staticStrategy(maxTokens: Int, overlapTokens: Int) -> ChunkingStrategy {
        ChunkingStrategy(
            type: "static",
            static: StaticChunkingStrategy(
                maxChunkSizeTokens: maxTokens,
                chunkOverlapTokens: overlapTokens
            )
        )
    }
}

/// Vector store file relationship
struct VectorStoreFile: Decodable, Identifiable {
    let id: String
    let object: String // "vector_store.file"
    let usageBytes: Int
    let createdAt: Int
    let vectorStoreId: String
    let status: String
    let lastError: VectorStoreFileError?
    let chunkingStrategy: ChunkingStrategy?
    let attributes: [String: String]?

    enum CodingKeys: String, CodingKey {
        case id, object, status, attributes
        case usageBytes = "usage_bytes"
        case createdAt = "created_at"
        case vectorStoreId = "vector_store_id"
        case lastError = "last_error"
        case chunkingStrategy = "chunking_strategy"
    }
}

/// Error information for vector store files
struct VectorStoreFileError: Decodable {
    let code: String
    let message: String
}

/// Response when listing vector store files
struct VectorStoreFileListResponse: Decodable {
    let object: String // "list"
    let data: [VectorStoreFile]
}

// MARK: - Streaming API Models

/// Represents different types of streaming events from the OpenAI Responses API.
/// Documentation based on: https://platform.openai.com/docs/api-reference/streaming
struct StreamingEvent: Decodable, CustomStringConvertible {
    /// Type of the streaming event.
    /// Common types include:
    /// - "response.created" - Initial event when response is created
    /// - "response.queued" - Response is queued for processing
    /// - "response.in_progress" - Response generation has started
    /// - "response.completed" - Final event with complete response
    /// - "response.output_item.added" - New output item (message, reasoning, etc.) added
    /// - "response.output_item.done" - Output item is complete
    /// - "response.content_part.added" - Content part added to an output item
    /// - "response.content_part.done" - Content part is complete
    /// - "response.output_text.delta" - Text token added to content
    /// - "response.output_text.done" - Text content is complete
    /// - "response.mcp_list_tools.added" - MCP server tools list added
    /// - "response.mcp_call.added" - MCP tool call initiated
    /// - "response.mcp_call.done" - MCP tool call completed
    /// - "response.mcp_approval_request.added" - MCP tool call requires approval
    let type: String

    /// Sequence number to maintain ordering of events
    let sequenceNumber: Int

    /// Full response object, present in some events like "response.created"
    let response: StreamingResponse?

    /// Error information for standalone "type":"error" events
    let errorInfo: StreamingError?

    /// Index in the output array where the item belongs
    let outputIndex: Int?

    /// ID of the item this event relates to
    let itemId: String?

    /// Index in the content array where the content belongs
    let contentIndex: Int?

    /// Text delta for output_text.delta events
    let delta: String?

    /// Item object for output_item events
    let item: StreamingItem?

    /// Part object for content_part events
    let part: StreamingPart?

    /// Partial image data for image generation events (base64 encoded)
    let partialImageB64: String?

    /// Index of the partial image for image generation events
    let partialImageIndex: Int?

    /// Some image generation payload variants include the base64 image under a generic key.
    /// We capture common alternates to improve compatibility across event shapes.
    let imageB64: String? // maps "image"
    let dataB64: String?  // maps "data"

    /// Screenshot data for computer use events (base64 encoded)
    let screenshotB64: String?

    /// Computer action data for computer use events
    let computerAction: String?

    // Annotation metadata for output_text.annotation.added (e.g., embedded file references)
    let fileId: String?
    let filename: String?
    let containerId: String?
    let annotationIndex: Int?

    /// Full annotation payload when provided as a nested object
    /// Some streaming payloads include annotation details under an `annotation` object rather than top-level fields.
    /// We decode it to improve robustness across event variants.
    let annotation: StreamingAnnotation?

    // MCP-specific fields
    /// Server label for MCP events
    let serverLabel: String?

    /// Tools array for mcp_list_tools events
    let tools: [[String: AnyCodable]]?

    /// Tool name for mcp_call and mcp_approval_request events
    let name: String?

    /// Arguments for mcp_call and mcp_approval_request events (JSON string)
    let arguments: String?

    /// Streaming delta payload for MCP arguments (JSON string fragment)
    let argumentsDelta: String?

    /// Output from mcp_call events (JSON string)
    let output: String?

    /// Error from failed mcp_call events
    let error: String?

    /// Approval request ID for mcp_approval_request events
    let approvalRequestId: String?

    enum CodingKeys: String, CodingKey {
        case type
        case sequenceNumber = "sequence_number"
        case response
        case outputIndex = "output_index"
        case itemId = "item_id"
        case contentIndex = "content_index"
        case delta
        case item
        case part
        case partialImageB64 = "partial_image_b64"
        case partialImageIndex = "partial_image_index"
        case imageB64 = "image"
        case dataB64 = "data"
        case screenshotB64 = "screenshot_b64"
        case computerAction = "computer_action"
        case fileId = "file_id"
        case filename
        case containerId = "container_id"
        case annotationIndex = "annotation_index"
        case annotation
        case serverLabel = "server_label"
        case tools
        case name
        case arguments
        case argumentsDelta = "arguments_delta"
        case output
        case error
        case approvalRequestId = "approval_request_id"
    }

    /// Custom decoder to handle polymorphic error field
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Decode standard fields
        type = try container.decode(String.self, forKey: .type)
        sequenceNumber = try container.decode(Int.self, forKey: .sequenceNumber)
        response = try container.decodeIfPresent(StreamingResponse.self, forKey: .response)
        outputIndex = try container.decodeIfPresent(Int.self, forKey: .outputIndex)
        itemId = try container.decodeIfPresent(String.self, forKey: .itemId)
        contentIndex = try container.decodeIfPresent(Int.self, forKey: .contentIndex)
        delta = try container.decodeIfPresent(String.self, forKey: .delta)
        item = try container.decodeIfPresent(StreamingItem.self, forKey: .item)
        part = try container.decodeIfPresent(StreamingPart.self, forKey: .part)
        partialImageB64 = try container.decodeIfPresent(String.self, forKey: .partialImageB64)
        partialImageIndex = try container.decodeIfPresent(Int.self, forKey: .partialImageIndex)
        imageB64 = try container.decodeIfPresent(String.self, forKey: .imageB64)
        dataB64 = try container.decodeIfPresent(String.self, forKey: .dataB64)
        screenshotB64 = try container.decodeIfPresent(String.self, forKey: .screenshotB64)
        computerAction = try container.decodeIfPresent(String.self, forKey: .computerAction)
        fileId = try container.decodeIfPresent(String.self, forKey: .fileId)
        filename = try container.decodeIfPresent(String.self, forKey: .filename)
        containerId = try container.decodeIfPresent(String.self, forKey: .containerId)
        annotationIndex = try container.decodeIfPresent(Int.self, forKey: .annotationIndex)
        annotation = try container.decodeIfPresent(StreamingAnnotation.self, forKey: .annotation)
        serverLabel = try container.decodeIfPresent(String.self, forKey: .serverLabel)
        tools = try container.decodeIfPresent([[String: AnyCodable]].self, forKey: .tools)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        arguments = try container.decodeStringOrJSONStringIfPresent(forKey: .arguments)
        argumentsDelta = try container.decodeStringOrJSONStringIfPresent(forKey: .argumentsDelta)
        output = try container.decodeStringOrJSONStringIfPresent(forKey: .output)
        approvalRequestId = try container.decodeIfPresent(String.self, forKey: .approvalRequestId)

        // Handle polymorphic error field
        // Try to decode as StreamingError object first (for standalone error events)
        if let errorObj = try? container.decodeIfPresent(StreamingError.self, forKey: .error) {
            errorInfo = errorObj
            error = nil
        } else {
            // Fall back to string (for MCP errors)
            errorInfo = nil
            error = try container.decodeIfPresent(String.self, forKey: .error)
        }
    }

    /// Provides a readable description of the event
    var description: String {
        var desc = "StreamingEvent(type: \"\(type)\", seq: \(sequenceNumber)"

        if let response = response {
            desc += ", response: \(response.id)"
        }

        if let outputIndex = outputIndex {
            desc += ", outputIndex: \(outputIndex)"
        }

        if let itemId = itemId {
            desc += ", itemId: \"\(itemId)\""
        }

        if let contentIndex = contentIndex {
            desc += ", contentIndex: \(contentIndex)"
        }

        if let delta = delta {
            let safeText = delta.count > 20 ? "\(delta.prefix(20))..." : delta
            desc += ", delta: \"\(safeText)\""
        }

        if let serverLabel = serverLabel {
            desc += ", serverLabel: \"\(serverLabel)\""
        }

        if let name = name {
            desc += ", name: \"\(name)\""
        }

        return desc + ")"
    }
}

/// Represents a nested annotation object attached to an output_text part
/// This includes file citation metadata for items produced inside tool containers (e.g., code interpreter).
struct StreamingAnnotation: Decodable {
    let type: String?
    let startIndex: Int?
    let endIndex: Int?
    let fileId: String?
    let filename: String?
    let containerId: String?

    enum CodingKeys: String, CodingKey {
        case type
        case startIndex = "start_index"
        case endIndex = "end_index"
        case fileId = "file_id"
        case filename
        case containerId = "container_id"
    }
}

/// Streaming response object with metadata
struct StreamingResponse: Decodable, CustomStringConvertible {
    /// Unique identifier for this response
    let id: String

    /// Status of the response: "queued", "in_progress", "completed", "failed"
    let status: String?

    /// Array of output items (messages, reasoning, etc.)
    let output: [StreamingOutputItem]?

    /// Token usage statistics (only in final response.completed event)
    let usage: StreamingUsage?

    /// The model that answered (a dated snapshot name, such as "gpt-6.2-sol-2026-11-17"). Recorded with the usage.
    var model: String? = nil

    /// Error information when status is "failed"
    let error: StreamingError?

    /// Provides a readable description of the response
    var description: String {
        var desc = "StreamingResponse(id: \"\(id)\""

        if let status = status {
            desc += ", status: \"\(status)\""
        }

        if let output = output, !output.isEmpty {
            desc += ", output: [\(output.count) items]"
        }

        if let usage = usage {
            desc += ", usage: \(usage)"
        }

        return desc + ")"
    }
}

/// Error information in streaming responses
struct StreamingError: Decodable {
    /// Error code
    let code: String?

    /// Error message
    let message: String
}

/// MCP tool call error information
struct MCPToolError: Decodable {
    /// Error type (e.g., "http_error", "timeout", etc.)
    let type: String

    /// HTTP status code or error code
    let code: Int?

    /// Error message
    let message: String
}

extension MCPToolError {
    private enum Keys: String, CodingKey { case type, code, message, content }

    /// An mcp_tool_execution_error carries `content` and no `message` (openai-python's McpToolCallError, read 2026-10-01).
    /// Requiring `message` failed the whole item, so its done event was dropped and the step never showed Failed.
    /// An error sent as a bare string is read as its message.
    init(from decoder: Decoder) throws {
        guard let container = try? decoder.container(keyedBy: Keys.self) else {
            self.init(type: "error", code: nil, message: try decoder.singleValueContainer().decode(String.self))
            return
        }
        let type = try? container.decodeIfPresent(String.self, forKey: .type)
        let message = try? container.decodeIfPresent(String.self, forKey: .message)
        let content = try? container.decodeIfPresent(AnyCodable.self, forKey: .content)
        self.init(
            type: type ?? "error",
            code: try? container.decodeIfPresent(Int.self, forKey: .code),
            message: message ?? MCPToolError.text(of: content?.value) ?? type ?? "error"
        )
    }

    /// The words in an error's content: a string, text parts, or an object's text or message.
    private static func text(of value: Any?) -> String? {
        switch value {
        case let string as String:
            return string.isEmpty ? nil : string
        case let list as [Any?]:
            let parts = list.compactMap { text(of: $0) }
            return parts.isEmpty ? nil : parts.joined(separator: " ")
        case let object as [String: Any?]:
            return text(of: object["text"] ?? nil) ?? text(of: object["message"] ?? nil)
        default:
            return nil
        }
    }
}

/// Streaming output item (message, reasoning, tool_call, mcp_list_tools, mcp_call, mcp_approval_request, etc.)
struct StreamingOutputItem: Decodable, CustomStringConvertible {
    /// Unique identifier for this output item
    let id: String

    /// Type of output: "message", "reasoning", "tool_call", "mcp_list_tools", "mcp_call", "mcp_approval_request", etc.
    let type: String

    /// Status of the item: "in_progress", "completed", etc.
    let status: String?

    /// Array of content items (text, images, etc.)
    let content: [StreamingContentItem]?

    /// Computer-use action batch payloads for GA computer calls.
    let actions: [[String: AnyCodable]]?

    /// Legacy single action payload for preview computer calls.
    let action: [String: AnyCodable]?

    /// Call identifier for function/computer tool calls.
    let callId: String?

    /// Safety checks that must be acknowledged before continuing.
    let pendingSafetyChecks: [SafetyCheck]?

    /// Summary blocks included with reasoning items
    let summary: [SummaryItem]?

    /// Role for message items: "user", "assistant", etc.
    let role: String?

    // MCP-specific fields
    /// Server label for MCP items
    let serverLabel: String?

    /// Tools array for mcp_list_tools items
    let tools: [[String: AnyCodable]]?

    /// Tool name for mcp_call and mcp_approval_request items
    let name: String?

    /// Arguments for mcp_call and mcp_approval_request items (JSON string)
    let arguments: String?

    /// Output from mcp_call items (JSON string)
    let output: String?

    /// Error from failed mcp_call items (structured error object)
    let error: MCPToolError?

    /// Approval request ID for linking approval responses
    let approvalRequestId: String?

    enum CodingKeys: String, CodingKey {
        case id, type, status, content, role
        case serverLabel = "server_label"
        case tools
        case name
        case arguments
        case output
        case error
        case approvalRequestId = "approval_request_id"
        case summary
        case callId = "call_id"
        case action
        case actions
        case pendingSafetyChecks = "pending_safety_checks"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        content = try container.decodeIfPresent([StreamingContentItem].self, forKey: .content)
        actions = try container.decodeIfPresent([[String: AnyCodable]].self, forKey: .actions)
        action = try container.decodeIfPresent([String: AnyCodable].self, forKey: .action)
        callId = try container.decodeIfPresent(String.self, forKey: .callId)
        pendingSafetyChecks = try container.decodeIfPresent([SafetyCheck].self, forKey: .pendingSafetyChecks)
        summary = try container.decodeIfPresent([SummaryItem].self, forKey: .summary)
        role = try container.decodeIfPresent(String.self, forKey: .role)
        serverLabel = try container.decodeIfPresent(String.self, forKey: .serverLabel)
        tools = try container.decodeIfPresent([[String: AnyCodable]].self, forKey: .tools)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        arguments = try container.decodeStringOrJSONStringIfPresent(forKey: .arguments)
        output = try container.decodeStringOrJSONStringIfPresent(forKey: .output)
        error = try container.decodeIfPresent(MCPToolError.self, forKey: .error)
        approvalRequestId = try container.decodeIfPresent(String.self, forKey: .approvalRequestId)
    }

    /// Provides a readable description of the output item
    var description: String {
        var desc = "StreamingOutputItem(id: \"\(id)\", type: \"\(type)\""
        if let serverLabel = serverLabel {
            desc += ", serverLabel: \"\(serverLabel)\""
        }
        if let name = name {
            desc += ", name: \"\(name)\""
        }
        return desc + ")"
    }
}

/// Content item within an output item
struct StreamingContentItem: Decodable, CustomStringConvertible {
    /// Type of content: "text", "image_url", etc.
    let type: String

    /// Text content if present
    let text: String?

    /// Image URL for screenshot or media content if present
    let imageURL: String?

    enum CodingKeys: String, CodingKey {
        case type
        case text
        case imageURL = "image_url"
    }

    /// Provides a readable description of the content item
    var description: String {
        var desc = "StreamingContentItem(type: \"\(type)\""

        if let text = text {
            let safeText = text.count > 20 ? "\(text.prefix(20))..." : text
            desc += ", text: \"\(safeText)\""
        }
        if let imageURL = imageURL {
            desc += ", image_url: \"\(imageURL)\""
        }

        return desc + ")"
    }

    /// Initialize from a ContentItem
    init(contentItem: ContentItem) {
        self.type = contentItem.type
        self.text = contentItem.text
        self.imageURL = contentItem.imageURL?.url
    }
}

/// Streaming item object
struct StreamingItem: Decodable, CustomStringConvertible {
    /// Unique identifier for this item
    let id: String

    /// Type of item: "message", "reasoning", "tool_call", etc.
    let type: String

    /// Status of the item: "in_progress", "completed", etc.
    let status: String?

    /// Array of content items (text, images, etc.)
    let content: [StreamingContentItem]?

    /// Role for message items: "user", "assistant", etc.
    let role: String?

    // Fields for function/tool calls
    /// Name of the tool or function (for tool_call items)
    let name: String?

    /// JSON string of arguments (for tool_call items)
    let arguments: String?

    /// ID of the call (for tool_call items)
    let callId: String?

    // Fields for computer_call items
    /// Action object for computer use calls (contains type, x, y, etc.)
    let action: [String: AnyCodable]?

    /// GA computer-use action batches returned by GPT-5.4.
    let actions: [[String: AnyCodable]]?

    /// Safety checks that need to be acknowledged before proceeding
    let pendingSafetyChecks: [SafetyCheck]?

    // Fields for MCP approval request items
    /// Server label for MCP approval requests
    let serverLabel: String?

    /// Tools array for `mcp_list_tools` streaming items
    let tools: [[String: AnyCodable]]?

    /// Approval request ID for MCP approval request items
    let approvalRequestId: String?

    /// Structured error payload when a tool call fails (e.g., MCP call.done with status=failed)
    let error: MCPToolError?

    /// The Python a code_interpreter_call ran, or nil if not available.
    let code: String?

    enum CodingKeys: String, CodingKey {
        case id, type, status, content, role, name, arguments, action, actions, error, tools, code
        case callId = "call_id"
        case pendingSafetyChecks = "pending_safety_checks"
        case serverLabel = "server_label"
        case approvalRequestId = "approval_request_id"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        content = try container.decodeIfPresent([StreamingContentItem].self, forKey: .content)
        role = try container.decodeIfPresent(String.self, forKey: .role)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        arguments = try container.decodeStringOrJSONStringIfPresent(forKey: .arguments)
        action = try container.decodeIfPresent([String: AnyCodable].self, forKey: .action)
        actions = try container.decodeIfPresent([[String: AnyCodable]].self, forKey: .actions)
        error = try container.decodeIfPresent(MCPToolError.self, forKey: .error)
        callId = try container.decodeIfPresent(String.self, forKey: .callId)
        pendingSafetyChecks = try container.decodeIfPresent([SafetyCheck].self, forKey: .pendingSafetyChecks)
        serverLabel = try container.decodeIfPresent(String.self, forKey: .serverLabel)
        tools = try container.decodeIfPresent([[String: AnyCodable]].self, forKey: .tools)
        approvalRequestId = try container.decodeIfPresent(String.self, forKey: .approvalRequestId)
        code = try? container.decodeIfPresent(String.self, forKey: .code)
    }

    /// Provides a readable description of the item
    var description: String {
        "StreamingItem(id: \"\(id)\", type: \"\(type)\")"
    }

    /// Initialize from an OutputItem (used when processing final response completion)
    init(outputItem: OutputItem) {
        self.id = outputItem.id
        self.type = outputItem.type
        self.status = "completed" // Items in final output are completed
        self.content = outputItem.content?.map { StreamingContentItem(contentItem: $0) }
        self.role = nil
        self.name = outputItem.name
        self.arguments = outputItem.arguments
        self.callId = outputItem.callId
        self.action = outputItem.action
        self.actions = outputItem.actions
        self.pendingSafetyChecks = outputItem.pendingSafetyChecks
        self.serverLabel = nil
        self.tools = nil
        self.approvalRequestId = nil
        self.error = nil
        self.code = nil
    }

    /// Initialize from a StreamingOutputItem (used in response completion)
    init(streamingOutputItem: StreamingOutputItem) {
        self.id = streamingOutputItem.id
        self.type = streamingOutputItem.type
        self.status = streamingOutputItem.status ?? "completed"
        self.content = streamingOutputItem.content
        self.role = streamingOutputItem.role
        self.name = streamingOutputItem.name
        self.arguments = streamingOutputItem.arguments
        self.callId = streamingOutputItem.callId
        self.action = streamingOutputItem.action
        self.actions = streamingOutputItem.actions
        self.pendingSafetyChecks = streamingOutputItem.pendingSafetyChecks
        self.serverLabel = streamingOutputItem.serverLabel
        self.tools = streamingOutputItem.tools
        self.approvalRequestId = streamingOutputItem.approvalRequestId
        self.error = streamingOutputItem.error
        self.code = nil
    }
}

/// Content part object
struct StreamingPart: Decodable, CustomStringConvertible {
    /// Type of part: "output_text", etc.
    let type: String

    /// Text content if present
    let text: String?

    /// Provides a readable description of the part
    var description: String {
        var desc = "StreamingPart(type: \"\(type)\""

        if let text = text {
            let safeText = text.count > 20 ? "\(text.prefix(20))..." : text
            desc += ", text: \"\(safeText)\""
        }

        return desc + ")"
    }
}

/// Token usage information
struct StreamingUsage: Decodable, CustomStringConvertible {
    /// Number of tokens in the input/prompt
    let inputTokens: Int

    /// Number of tokens in the output/completion
    let outputTokens: Int

    /// Total number of tokens used (input + output)
    let totalTokens: Int

    /// Prompt-cache reads and writes reported by the API
    let inputTokenDetails: InputTokenDetails?

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case totalTokens = "total_tokens"
        case inputTokenDetails = "input_tokens_details"
    }

    /// Provides a readable description of the usage
    var description: String {
        let cached = inputTokenDetails?.cachedTokens ?? 0
        let written = inputTokenDetails?.cacheWriteTokens ?? 0
        return "StreamingUsage(in: \(inputTokens), out: \(outputTokens), total: \(totalTokens), cacheRead: \(cached), cacheWrite: \(written))"
    }
}

/// Represents a safety check that needs to be acknowledged
struct SafetyCheck: Decodable, CustomStringConvertible {
    /// Unique identifier for this safety check
    let id: String

    /// Type of safety check: "malicious_instructions", "irrelevant_domain", "sensitive_domain"
    let code: String

    /// Human-readable message describing the safety concern
    let message: String

    /// Provides a readable description of the safety check
    var description: String {
        "SafetyCheck(id: \"\(id)\", code: \"\(code)\", message: \"\(message)\")"
    }
}

/// Represents an MCP approval request waiting for user decision
struct MCPApprovalRequest: Identifiable, Codable {
    let id: String                    // approval_request_id
    let toolName: String              // name of the tool being called
    let serverLabel: String           // server label (e.g., "Dropbox", "notion")
    let arguments: String             // JSON string of arguments
    var status: ApprovalStatus        // pending, approved, rejected
    var reason: String?               // Optional reason for decision

    enum ApprovalStatus: String, Codable {
        case pending
        case approved
        case rejected
    }
}

/// Shared by value copies of an unchanged message; image replacement gets a fresh cache.
nonisolated private final class MessageImageEncodingCache: @unchecked Sendable {
    private let lock = NSLock()
    private var cachedData: [Data]?

    func data(for images: [UIImage]) throws -> [Data] {
        try lock.withLock {
            if let cachedData { return cachedData }
            let data = try images.map { image in
                guard let data = image.pngData() else {
                    throw EncodingError.invalidValue(image, .init(codingPath: [], debugDescription: "Unable to encode an attached image."))
                }
                return data
            }
            cachedData = data
            return data
        }
    }
}
