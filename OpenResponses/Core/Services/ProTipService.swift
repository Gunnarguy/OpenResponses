import Combine
import Foundation

/// The one line in the chat that says OpenResponses Pro exists (3.3). Shown once on a device, ever, and never again.
///
/// Why: Pro (3.1) was offered only in Settings and where a locked feature is tapped, so most people never learned it
/// existed. Its first buyer (2026-12-14, Belgium) had used the app for 32 days before buying.
///
/// When: after the third answer that finished cleanly with the person's own key, counted from 3.3 on. Never while
/// Pro is unlocked, never in Explore Demo, never under tests, and never on the answer that also asks for a rating
/// (`ReviewPromptService`); then it waits for the next clean answer. Counted with `ReviewPromptService.outcome`, so
/// "clean" means the same thing for both.
///
/// Shown once means: marked shown the moment it appears. It goes away when the person closes it, opens Pro from it,
/// or sends the next message.
@MainActor
final class ProTipService: ObservableObject {
    static let shared = ProTipService()

    @Published private(set) var isVisible = false

    private let defaults: UserDefaults
    private let cleanKey = "proTip.cleanAnswers"
    private let shownKey = "proTip.shown"
    nonisolated static let minimumCleanAnswers = 3
    private let isTesting: Bool

    /// Launch argument `-proTip.disabled YES` keeps the line off. Unit tests are caught by `runningUnderTests`, but a
    /// UI test's app process has no XCTest environment, so UI tests and screenshot runs pass this instead.
    nonisolated static let disabledKey = "proTip.disabled"

    /// `isTesting` is for the unit tests, which pass false to see the line appear; the app leaves it alone.
    init(defaults: UserDefaults = .standard, isTesting: Bool? = nil) {
        self.defaults = defaults
        self.isTesting = isTesting ?? (ProTipService.runningUnderTests || defaults.bool(forKey: ProTipService.disabledKey))
    }

    var wasShown: Bool { defaults.bool(forKey: shownKey) }

    /// ContentView calls this each time a chat turn stops streaming, after `ReviewPromptService.noteTurnEnded`.
    func noteTurnEnded(lastMessage: ChatMessage?, exploreDemo: Bool, isPro: Bool, ratingPending: Bool) {
        guard ReviewPromptService.outcome(of: lastMessage, exploreDemo: exploreDemo) == .clean else { return }
        let clean = defaults.integer(forKey: cleanKey) + 1
        defaults.set(clean, forKey: cleanKey)
        guard
            Self.shouldShow(
                cleanAnswers: clean, alreadyShown: wasShown, isPro: isPro, ratingPending: ratingPending,
                isTesting: isTesting)
        else { return }
        defaults.set(true, forKey: shownKey)
        isVisible = true
    }

    /// The person closed the line, opened Pro from it, or sent the next message.
    func dismiss() {
        isVisible = false
    }

    /// Pure, so every rule above is pinned by a test. `cleanAnswers` includes the answer that just finished.
    nonisolated static func shouldShow(
        cleanAnswers: Int, alreadyShown: Bool, isPro: Bool, ratingPending: Bool, isTesting: Bool
    ) -> Bool {
        guard !isTesting, !alreadyShown, !isPro, !ratingPending else { return false }
        return cleanAnswers >= minimumCleanAnswers
    }

    /// The line itself. On the Mac there is no share extension and no App Shortcuts phrases for Siri; the actions are
    /// in the Shortcuts app (docs/share-shortcuts-mac.md), so it names that only.
    nonisolated static func text(price: String?) -> String {
        #if os(macOS)
        let what = "Ask from the Shortcuts app."
        #else
        let what = "Ask from Siri or the Action button, or share into a chat from any app."
        #endif
        if let price { return "\(what) That's OpenResponses Pro, \(price) once." }
        return "\(what) That's OpenResponses Pro, a one-time purchase."
    }

    nonisolated static var runningUnderTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
