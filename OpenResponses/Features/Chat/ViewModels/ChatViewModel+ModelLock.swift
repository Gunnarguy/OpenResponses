import Foundation

/// Ask Before Switching Models (Settings > Model & Reasoning), off by default. Without it, a preset naming a model
/// OpenAI is retiring moves to the replacement on its own (`migrateRetiredModel`), and the next message goes there.
/// With it on, the preset keeps its model, the chat bar marks it, and a send waits with the draft still in the box
/// until the user approves the replacement. A user asked for this on 2026-12-03: "will the app keep my draft unsent
/// until I explicitly approve sending it to the replacement model?" App-wide in UserDefaults rather than a Prompt
/// field, so saved presets decode exactly as before.
enum ModelLock {
    static let storageKey = "askBeforeSwitchingModels"
    static let defaultValue = false
    /// Retiring models the user chose to keep using, lowercased.
    static let keptModelsKey = "modelLockKeptModels"
    /// Every model ID from the account's last GET /models ("Lists the currently available models", OpenAI's API
    /// reference, read 2026-12-03), written by `ChatViewModel.refreshAccountModels`.
    static let listedModelsKey = "accountListedModelIDs"

    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: storageKey) as? Bool ?? defaultValue
    }

    private static func key(_ model: String) -> String {
        model.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// The date the account's model list gives for shutting the model down, if any.
    static func shutdownDate(for model: String) -> Date? {
        ModelCatalogStore.shared.shutdownDate(for: key(model))
    }

    /// OpenAI still serves the model: the account's last model list has it, and any shutdown date it gives is ahead.
    /// OpenAI's deprecations page: a deprecated model "You can still use ... until its shutdown date."
    static func isStillServed(_ model: String, now: Date = Date()) -> Bool {
        let listed = Set((UserDefaults.standard.stringArray(forKey: listedModelsKey) ?? []).map(key))
        guard listed.contains(key(model)) else { return false }
        if let date = shutdownDate(for: model) { return date > now }
        return true
    }

    /// Keeping is offered only when OpenAI still serves the model and the app knows its settings, so the request goes
    /// out as it did before the model was retired rather than with its tools and reasoning dropped.
    static func canKeep(_ model: String) -> Bool {
        isStillServed(model) && ModelCompatibilityService.shared.capabilitiesIgnoringRetirement(for: model) != nil
    }

    /// The user chose to keep this retiring model, the lock is on, and OpenAI still serves it.
    static func isKeeping(_ model: String) -> Bool {
        guard isEnabled else { return false }
        let kept = UserDefaults.standard.stringArray(forKey: keptModelsKey) ?? []
        return kept.contains(key(model)) && isStillServed(model)
    }

    static func keep(_ model: String) {
        var kept = UserDefaults.standard.stringArray(forKey: keptModelsKey) ?? []
        if !kept.contains(key(model)) { kept.append(key(model)) }
        UserDefaults.standard.set(kept, forKey: keptModelsKey)
    }

    static func formattedDate(_ date: Date) -> String {
        // OpenAI publishes a shutdown day, parsed as midnight UTC. Formatting it in the device's time zone showed the day
        // before west of UTC ("January 13" for 2027-01-14 in Pacific time, seen 2026-12-19), so the day is read in UTC.
        var style = Date.FormatStyle(date: .long, time: .omitted)
        style.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return date.formatted(style)
    }
}

/// A send held by Ask Before Switching Models: the draft, the model it would have gone to, the replacement, and every
/// other setting the switch would change.
enum ModelSwitchChoice: Equatable { case keep, switchAndSend, switchOnly, cancel }

struct ModelSwitchRequest: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let bypassMCPGate: Bool
    let fromModel: String
    let toModel: String
    let otherChanges: [String]
    /// OpenAI still serves `fromModel` and the app knows its settings, so Keep Using is offered.
    var canKeep: Bool = false
    /// From the account's model list, when it gives one.
    var shutdownDate: Date? = nil
    /// OpenAI still lists `fromModel` for this account (it may still be unkeepable when the app lacks its settings).
    var stillServed: Bool = false

    var title: String { canKeep ? "\(fromModel) is being retired" : "Switch to \(toModel)?" }

    /// The choices the prompt offers, in order. Cancel is always the last one: the Mac sheet draws its buttons from
    /// this list, after a four-button alert there dropped Cancel.
    var choices: [ModelSwitchChoice] { (canKeep ? [.keep] : []) + [.switchAndSend, .switchOnly, .cancel] }

    func label(for choice: ModelSwitchChoice) -> String {
        switch choice {
        case .keep: "Keep Using \(fromModel)"
        case .switchAndSend: "Switch and Send"
        case .switchOnly: "Switch Only"
        case .cancel: "Cancel"
        }
    }

    var message: String {
        var lines: [String] = []
        let when = shutdownDate.map { " on \(ModelLock.formattedDate($0))" } ?? ""
        if canKeep {
            lines.append("OpenAI is retiring \(fromModel) and shuts it down\(when.isEmpty ? " on a date your account's model list doesn't give yet" : when). It still answers until then. Its replacement is \(toModel).")
        } else if stillServed {
            lines.append("OpenAI is retiring \(fromModel)\(when.isEmpty ? "" : ", shutting it down" + when), and its replacement is \(toModel). This version of the app doesn't have \(fromModel)'s settings, so it can't send to it as before.")
        } else {
            lines.append("OpenAI no longer lists \(fromModel) for your account, and its replacement is \(toModel).")
        }
        lines.append("Your message hasn't been sent.")
        if !otherChanges.isEmpty {
            lines.append("Switching also changes: " + otherChanges.joined(separator: "; ") + ".")
        }
        if canKeep {
            lines.append("Keep Using sends this and later messages to \(fromModel) without asking again until OpenAI stops serving it.")
        }
        lines.append("Cancel keeps your message in the box and the model as it is.")
        return lines.joined(separator: "\n\n")
    }
}

extension ChatViewModel {
    /// The settings that differ between a preset and what the switch would make of it, in words for the alert.
    static func modelSwitchChanges(from old: Prompt, to new: Prompt) -> [String] {
        var changes: [String] = []
        if old.currentOptions.reasoningMode != new.currentOptions.reasoningMode {
            changes.append(new.currentOptions.reasoningMode == "pro" ? "pro reasoning turns on" : "pro reasoning turns off")
        }
        if old.reasoningEffort != new.reasoningEffort {
            changes.append("reasoning effort \(old.reasoningEffort) to \(new.reasoningEffort)")
        }
        if old.reasoningSummary != new.reasoningSummary {
            changes.append("reasoning summary \(old.reasoningSummary) to \(new.reasoningSummary)")
        }
        if old.enableComputerUse && !new.enableComputerUse {
            changes.append("the browser tool turns off")
        }
        if old.serviceTier != new.serviceTier {
            changes.append("service tier \(old.serviceTier) to \(new.serviceTier)")
        }
        return changes
    }

    /// What the active preset would become if the switch were approved, or nil when its model isn't being retired.
    func approvedModelSwitch(of prompt: Prompt) -> Prompt? {
        guard CurrentModelCatalog.isRetired(prompt.openAIModel) else { return nil }
        var next = prompt
        migrateRetiredModel(in: &next, approved: true)
        _ = enforceReasoningDefaults(for: &next, previousModelId: prompt.openAIModel)
        _ = enforceResponsesAPIConstraints(for: &next)
        if next.enableComputerUse,
           !ModelCompatibilityService.shared.isToolSupported(.computer, for: next.openAIModel, isStreaming: next.enableStreaming) {
            next.enableComputerUse = false
            next.ultraStrictComputerUse = false
        }
        return next
    }

    /// Holds the send when the lock is on and the active model is being retired. True when it held it.
    func holdSendForModelSwitchIfNeeded(text: String, bypassMCPGate: Bool) -> Bool {
        let model = activePrompt.openAIModel
        guard ModelLock.isEnabled, !ModelLock.isKeeping(model), let next = approvedModelSwitch(of: activePrompt) else { return false }
        pendingModelSwitch = ModelSwitchRequest(
            text: text,
            bypassMCPGate: bypassMCPGate,
            fromModel: model,
            toModel: next.openAIModel,
            otherChanges: Self.modelSwitchChanges(from: activePrompt, to: next),
            canKeep: ModelLock.canKeep(model),
            shutdownDate: ModelLock.shutdownDate(for: model),
            stillServed: ModelLock.isStillServed(model)
        )
        logActivity("Held the message: \(activePrompt.openAIModel) is being retired")
        return true
    }

    /// Moves the active preset to the replacement, notes the switch in the chat, and sends the held message when asked.
    func approveModelSwitch(send: Bool) {
        guard let request = pendingModelSwitch else { return }
        pendingModelSwitch = nil
        guard let next = approvedModelSwitch(of: activePrompt) else { return }
        _ = replaceActivePrompt(with: next, previousModelId: request.fromModel)
        saveActivePrompt()
        messages.append(ChatMessage(role: .system, text: "Switched from \(request.fromModel) to \(activePrompt.openAIModel)."))
        if send {
            sendUserMessage(request.text, bypassMCPGate: request.bypassMCPGate)
        }
    }

    /// Keeps the retiring model while OpenAI still serves it, notes that in the chat, and sends the held message to it.
    /// Later sends go to it without asking until OpenAI stops listing it or its shutdown date passes.
    func keepRetiringModel() {
        guard let request = pendingModelSwitch, request.canKeep else { return }
        pendingModelSwitch = nil
        ModelLock.keep(request.fromModel)
        let when = request.shutdownDate.map { " until OpenAI shuts it down on \(ModelLock.formattedDate($0))" } ?? " while OpenAI still serves it"
        messages.append(ChatMessage(role: .system, text: "Kept \(request.fromModel)\(when)."))
        sendUserMessage(request.text, bypassMCPGate: request.bypassMCPGate)
    }

    /// Leaves the model as it is. Nothing is sent, and the draft stays in the box (ChatView does not clear it).
    func declineModelSwitch() {
        guard pendingModelSwitch != nil else { return }
        pendingModelSwitch = nil
        logActivity("Kept the model; nothing was sent")
    }
}
