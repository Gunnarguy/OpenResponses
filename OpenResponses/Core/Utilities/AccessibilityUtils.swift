import SwiftUI

/// Extensions and utilities to improve accessibility throughout the app.
enum AccessibilityUtils {
    /// Common accessibility identifiers used for UI testing.
    enum Identifier {
        static let chatInput = "chatInputTextField"
        static let sendButton = "sendMessageButton"
        static let settingsButton = "settingsButton"
        static let clearConversationButton = "clearConversationButton"
        static let apiKeyField = "apiKeySecureField"
        static let messagesScrollView = "messagesScrollView"
        static let stopStreamingButton = "stopStreamingButton"
        static let fileAttachButton = "fileAttachButton"
        static let modelPicker = "modelPicker"
        static let systemInstructionsField = "systemInstructionsField"
        static let uploadFileButton = "uploadFileButton"
        static let createVectorStoreButton = "createVectorStoreButton"
        static let addPresetButton = "addPresetButton"
        static let editButton = "editButton"
        static let webSearchLocationPicker = "webSearchLocationPicker"
        static let imageGenerationSizePicker = "imageGenerationSizePicker"
        static let mcpServerURLField = "mcpServerURLField"
        static let customToolNameField = "customToolNameField"
    }
    
    /// Common accessibility hints for UI elements.
    enum Hint {
        static let chatInput = "Type your message here to chat with the AI assistant"
        static let sendButton = "Send your message to the AI assistant"
        static let settingsButton = "Open settings to configure the app"
        static let clearConversation = "Clear the current conversation history"
        static let apiKeyField = "Enter your OpenAI API key here"
        static let fileAttachButton = "Attach a file to your message"
        static let stopStreaming = "Cancels the current AI response"
        static let modelPicker = "Select which OpenAI model to use for conversations"
        static let systemInstructions = "Enter instructions that will guide the AI assistant's behavior"
        static let uploadFile = "Upload documents or images for the AI to analyze"
        static let createVectorStore = "Create a new vector store to organize files for AI search"
        static let addPreset = "Create a new prompt preset from current settings"
        static let editMode = "Enter edit mode to delete items"
    }
}

// MARK: - View Extensions for Accessibility

extension View {
    /// Sets commonly used accessibility attributes for a view.
    /// - Parameters:
    ///   - label: The accessibility label.
    ///   - hint: The accessibility hint.
    ///   - identifier: The accessibility identifier (for UI testing).
    ///   - traits: The accessibility traits.
    /// - Returns: A view with the accessibility attributes set.
    func accessibilityConfiguration(
        label: String? = nil,
        hint: String? = nil,
        identifier: String? = nil,
        traits: AccessibilityTraits? = nil
    ) -> some View {
        return self
            .modifier(AccessibilityConfigurationModifier(
                label: label,
                hint: hint,
                identifier: identifier,
                traits: traits
            ))
    }
    
    /// Makes a view more accessible for screen readers by ensuring adequate tap target size.
    /// - Parameter extraPadding: Additional padding to add around the view.
    /// - Returns: A view with enhanced touch area.
    func accessibleTapTarget(extraPadding: CGFloat = 8) -> some View {
        self
            .padding(extraPadding)
            .contentShape(Rectangle())
    }
}

// MARK: - Accessibility Color Extensions

extension Color {
    /// Returns a high-contrast version of the color suitable for text.
    /// - Returns: A color with higher contrast suitable for text.
    func accessibleTextColor() -> Color {
        // This is a simple implementation; you may want to use a more sophisticated approach
        // based on the color's luminance.
        return self.opacity(1.0)
    }
    
    /// Secondary text that keeps at least 4.5:1 contrast on the system background in both appearances
    /// (about 7.8:1 in light mode, 12:1 in dark). `.secondary` measures about 3.5:1 on white, which fails
    /// the accessibility audit for caption-size text.
    #if os(macOS)
    static let accessibleSecondaryText = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(white: 0.78, alpha: 1) : NSColor(white: 0.32, alpha: 1)
    })
    #else
    static let accessibleSecondaryText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.78, alpha: 1) : UIColor(white: 0.32, alpha: 1)
    })
    #endif

    /// The user's sent-message bubble: one solid blue in both appearances, so white text measures 5.4:1 whatever
    /// is behind the bubble. The earlier `Color.accentColor.opacity(0.8)` let the white chat background show
    /// through in light mode (about #3395FF, 3.05:1, which the accessibility audit failed on 2026-12-18); in
    /// dark mode it showed as about #086ACC, which this color matches closely.
    static let userBubbleBackground = Color(red: 0, green: 0x66 / 255, blue: 0xD6 / 255)

    /// Icons and controls drawn on `userBubbleBackground` (the copy, share and more buttons). `.secondary` on that
    /// blue measures under 2:1.
    static let onUserBubble = Color.white.opacity(0.9)

    /// Tinted caption text on light chips and material (the chat's Details button). The system blue on iOS 27.3,
    /// #0088FF, measured 3.25:1 on that chip's #F5F6F5 material and failed the accessibility audit in Xcode Cloud
    /// run 66 (2026-12-19). This is #005FCC in light mode (5.5:1 on #F5F6F5, 4.9:1 on the gray assistant bubble)
    /// and #66B2FF in dark mode (5.1:1 on #3A3A3C, 7.6:1 on #1C1C1E).
    #if os(macOS)
    static let accessibleTint = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0x66 / 255, green: 0xB2 / 255, blue: 1, alpha: 1)
            : NSColor(red: 0, green: 0x5F / 255, blue: 0xCC / 255, alpha: 1)
    })
    #else
    static let accessibleTint = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x66 / 255, green: 0xB2 / 255, blue: 1, alpha: 1)
            : UIColor(red: 0, green: 0x5F / 255, blue: 0xCC / 255, alpha: 1)
    })
    #endif

    /// A solid chip behind `accessibleTint` text: secondarySystemBackground (#F2F2F7 light, #1C1C1E dark), so the
    /// tint measures 5.4:1 in light mode and 7.6:1 in dark whatever scrolls underneath.
    #if os(macOS)
    static let chipBackground = Color(nsColor: .controlBackgroundColor)
    #else
    static let chipBackground = Color(uiColor: .secondarySystemBackground)
    #endif

    /// Returns a color that is appropriate for text on top of the given background color.
    /// - Parameter backgroundColor: The background color.
    /// - Returns: A text color with good contrast against the background.
    static func accessibleTextColor(for backgroundColor: Color) -> Color {
        // Simple implementation - use white for dark backgrounds and black for light backgrounds
        // A more sophisticated implementation would calculate the contrast ratio
        return .primary
    }
}

// MARK: - Accessibility Modifiers

/// A view modifier that applies accessibility configuration.
struct AccessibilityConfigurationModifier: ViewModifier {
    let label: String?
    let hint: String?
    let identifier: String?
    let traits: AccessibilityTraits?
    
    func body(content: Content) -> some View {
        content
            .transformIf(label != nil) { content in
                content.accessibilityLabel(Text(label!))
            }
            .transformIf(hint != nil) { content in
                content.accessibilityHint(Text(hint!))
            }
            .transformIf(identifier != nil) { content in
                content.accessibilityIdentifier(identifier!)
            }
            .transformIf(traits != nil) { content in
                content.accessibilityAddTraits(traits!)
            }
    }
}

// MARK: - Helper Extensions

extension View {
    /// Conditionally applies a transformation to a view.
    /// - Parameters:
    ///   - condition: The condition that determines if the transformation is applied.
    ///   - transform: The transformation to apply to the view.
    /// - Returns: The transformed view if the condition is true, otherwise the original view.
    @ViewBuilder func transformIf<T: View>(
        _ condition: Bool,
        transform: (Self) -> T
    ) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}
