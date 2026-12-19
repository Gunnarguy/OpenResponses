//
//  MessageMetadataView.swift
//  OpenResponses
//
//  Playground-style metadata display for assistant messages.
//  Shows message ID and token breakdown for transparency.
//

import SwiftUI

struct MessageMetadataView: View {
    let message: ChatMessage
    @State private var showCopied: Bool = false
    @ObservedObject private var proStore = ProStore.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Message ID (for assistant messages with token usage)
            if message.role == .assistant, message.tokenUsage != nil {
                HStack(spacing: 6) {
                    Image(systemName: "number")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("message_id:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text(message.id.uuidString.prefix(8) + "...")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    
                    Button {
                        copyToClipboard(message.id.uuidString, label: "Message ID")
                    } label: {
                        Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                            .font(.caption2)
                            .foregroundColor(showCopied ? .green : .secondary)
                    }
                    .buttonStyle(BorderlessButtonStyle())
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            
            // Token usage breakdown (if available)
            if message.role == .assistant, let usage = message.tokenUsage {
                HStack(spacing: 12) {
                    if let input = usage.input {
                        tokenBadge(label: "in", value: input, color: .blue)
                    }
                    if let output = usage.output {
                        tokenBadge(label: "out", value: output, color: .green)
                    } else if let estimated = usage.estimatedOutput {
                        tokenBadge(label: "out (est)", value: estimated, color: .orange)
                    }
                    if let total = usage.total {
                        tokenBadge(label: "total", value: total, color: .purple)
                    }
                }
                if (usage.cachedInput ?? 0) > 0 || (usage.cacheWrite ?? 0) > 0 {
                    HStack(spacing: 12) {
                        if let cached = usage.cachedInput, cached > 0 {
                            tokenBadge(label: "cache read", value: cached, color: .cyan)
                        }
                        if let written = usage.cacheWrite, written > 0 {
                            tokenBadge(label: "cache write", value: written, color: .indigo)
                        }
                    }
                }
                // Estimated cost in dollars (3.3, OpenResponses Pro). Nothing for a model without a price or an
                // answer without final counts; the token counts above stay free.
                if let cost = ModelPricing.cost(of: usage) {
                    costRow(cost)
                }
            }
            
            // File IDs from artifacts (for code interpreter outputs)
            if let artifacts = message.artifacts, !artifacts.isEmpty {
                ForEach(artifacts, id: \.id) { artifact in
                    HStack(spacing: 6) {
                        Image(systemName: "doc.text")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        
                        Text("file_id:")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        
                        Text(String(artifact.fileId.prefix(12)) + "...")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                        
                        Button {
                            copyToClipboard(artifact.fileId, label: "File ID")
                        } label: {
                            Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                                .font(.caption2)
                                .foregroundColor(showCopied ? .green : .secondary)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
    }
    
    // MARK: - Helpers

    /// With Pro, the estimate. Without it, the same row locked; it opens the Pro sheet.
    @ViewBuilder
    private func costRow(_ cost: Double) -> some View {
        if proStore.isPro {
            HStack(spacing: 4) {
                Text("Estimated cost")
                    .font(.caption2)
                    .foregroundStyle(Color.accessibleSecondaryText)
                Text(ModelPricing.format(cost))
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Estimated cost \(ModelPricing.format(cost))")
            .accessibilityHint(ModelPricing.footnote)
            .help(ModelPricing.footnote)
        } else {
            Button {
                proStore.showPaywall(.conversationCost)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .accessibilityHidden(true)
                    Text("Estimated cost · Pro")
                        .font(.caption2)
                }
                .foregroundStyle(Color.accessibleSecondaryText)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Estimated cost, part of OpenResponses Pro")
            .accessibilityHint("Opens the OpenResponses Pro page")
            .accessibilityIdentifier("message.cost.locked")
        }
    }
    
    private func tokenBadge(label: String, value: Int, color: Color) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text("\(value)")
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(color)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
    
    private func copyToClipboard(_ text: String, label: String) {
        UIPasteboard.general.string = text
        showCopied = true
        
        // Reset after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showCopied = false
        }
        
        // Haptic feedback
        #if !os(macOS)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        #endif
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 16) {
        MessageMetadataView(
            message: ChatMessage(
                id: UUID(),
                role: .assistant,
                text: "Sample response",
                tokenUsage: TokenUsage(
                    estimatedOutput: nil,
                    input: 150,
                    output: 350,
                    total: 500
                )
            )
        )
        
        MessageMetadataView(
            message: ChatMessage(
                id: UUID(),
                role: .assistant,
                text: "Sample with artifacts",
                tokenUsage: TokenUsage(
                    estimatedOutput: nil,
                    input: 200,
                    output: 450,
                    total: 650
                ),
                artifacts: [
                    CodeInterpreterArtifact(
                        id: "artifact_123",
                        fileId: "file-abc123xyz",
                        filename: "output.csv",
                        containerId: "container_456",
                        mimeType: "text/csv",
                        content: .text("Sample CSV data")
                    )
                ]
            )
        )
    }
    .padding()
}
