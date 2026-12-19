//
//  ScreenshotMode.swift
//  OpenResponses
//
//  App Store screenshot mode, DEBUG builds only (docs/store-screenshots-plan.md). Nothing here is compiled into a
//  Release build, and without the launch argument every entry point below returns nil, empty or does nothing.
//
//  Launch arguments:
//    --screenshot                  onboarding done, data-sharing notice accepted, no rating request, no Pro line,
//                                  no Explore welcome sheet, an empty conversation store in a temporary folder, an
//                                  in-memory connector store, and no model-list or registry request.
//    --screenshot-scene <id>       opens on one staged scene (ScreenshotMode.Scene), drawn by the app's own views
//                                  from the canned data in ScreenshotScenes.swift.
//    --screenshot-scroll <points>  scrolls the front screen's list that far down before the capture (iPhone, iPad).
//
//  Settings are overridden in the argument domain of UserDefaults, which is never written to disk, and the staged
//  chat lives in a temporary folder, so a launch with these arguments changes nothing the app has saved.
//

#if DEBUG
import SwiftUI

enum ScreenshotMode {
    /// One staged screen. The raw value is the id `--screenshot-scene` takes and the capture's file name.
    nonisolated enum Scene: String, CaseIterable, Identifiable, Sendable {
        case modelLock = "model-lock"
        case webSearch = "web-search"
        case requestInspector = "request-inspector"
        case python
        case modelPicker = "model-picker"
        case connectors
        case decisions
        case workbench

        var id: String { rawValue }

        /// The Settings page the scene opens on, if it is one.
        var settingsPage: SettingsPage? {
            switch self {
            case .connectors: return .connections
            case .decisions: return .decisions
            case .workbench: return .workbench
            default: return nil
            }
        }
    }

    nonisolated static let isEnabled = CommandLine.arguments.contains("--screenshot")
    nonisolated static let scene: Scene? = isEnabled ? value(after: "--screenshot-scene").flatMap(Scene.init(rawValue:)) : nil
    nonisolated static let scroll: Double? = isEnabled ? value(after: "--screenshot-scroll").flatMap(Double.init) : nil

    nonisolated private static func value(after flag: String) -> String? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    // MARK: - Hooks (each is called from one line in an existing file)

    /// OpenResponsesApp.init, before anything reads a setting.
    static func prepare() {
        guard isEnabled else { return }
        var overrides = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        overrides["hasCompletedOnboarding"] = true
        overrides[AppFeatureFlags.aiDataSharingConsentVersionKey] = AppFeatureFlags.aiDataSharingConsentVersion
        overrides[ProTipService.disabledKey] = true
        overrides["exploreModeEnabled"] = false
        // One rating request per version: recording this version as asked keeps the sheet away.
        overrides["reviewPrompt.lastAskedVersion"] = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        // The model menus list the built-in catalog; the Decisions page opens on its built-in example.
        overrides["accountModels"] = [String]()
        overrides["decisionsQuestions.v1"] = Data()
        // Ask Before Switching Models is on only in its own scene, with the account list that scene needs.
        overrides[ModelLock.storageKey] = scene == .modelLock
        overrides[ModelLock.keptModelsKey] = [String]()
        overrides["accountModelShutdowns"] = scene == .modelLock ? ScreenshotScenes.shutdowns : [String: String]()
        // Set before anything below touches ModelCatalogStore.shared, which reads the shutdown dates once, when it is made.
        UserDefaults.standard.setVolatileDomain(overrides, forName: UserDefaults.argumentDomain)
        overrides[ModelLock.listedModelsKey] = scene == .modelLock ? ScreenshotScenes.listedModels : [String]()
        UserDefaults.standard.setVolatileDomain(overrides, forName: UserDefaults.argumentDomain)
    }

    /// AppContainer.makeChatViewModel: the chat for a screenshot launch, or nil for a normal one.
    static func makeChatViewModel(computerService: ComputerService) -> ChatViewModel? {
        guard isEnabled else { return nil }
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScreenshotConversations-\(UUID().uuidString)", isDirectory: true)
        let viewModel = ChatViewModel(api: OfflineOpenAIService(), computerService: computerService,
                                      storageService: ConversationStorageService(storageURL: folder),
                                      startBackgroundWork: false)
        viewModel.activePrompt = Prompt.defaultPrompt()
        if let scene { ScreenshotScenes.stage(scene, on: viewModel) }
        return viewModel
    }

    /// MCPConnectionStore.shared: a store that never touches the Keychain, holding the connectors scene's accounts.
    static var connectionStore: MCPConnectionStore? {
        guard isEnabled else { return nil }
        let archive = scene == .connectors ? ScreenshotScenes.connectionArchive : nil
        return MCPConnectionStore(read: { archive }, write: { _ in })
    }

    /// SettingsHomeView's navigation path on iPhone and iPad.
    static var settingsPath: [SettingsPage] {
        #if os(macOS)
        []
        #else
        scene?.settingsPage.map { [$0] } ?? []
        #endif
    }

    /// SettingsHomeView's selected page on the Mac.
    static var macSettingsPage: SettingsPage? { scene?.settingsPage }

    /// DecisionsView's answers.
    static var decisionsResult: DecisionsResult? { scene == .decisions ? ScreenshotScenes.decisionsResult : nil }

    /// APIWorkbenchView.onAppear: feeds the session a canned stream through the same `receive` a live stream uses.
    static func stageWorkbench(_ session: APIWorkbenchSession) {
        guard scene == .workbench, session.transcript.isEmpty else { return }
        for event in ScreenshotScenes.workbenchEvents { session.receive(event) }
    }

    // MARK: - Scrolling

    #if os(iOS)
    /// Scrolls the tallest scrollable list of the front screen to `points` from its top.
    static func scrollFrontScreen(to points: Double) {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) ?? windows.first else { return }
        var controller = window.rootViewController
        while let presented = controller?.presentedViewController { controller = presented }
        guard let root = controller?.view else { return }
        var best: UIScrollView?
        func walk(_ view: UIView) {
            if let scroll = view as? UIScrollView, scroll.contentSize.height > scroll.bounds.height,
               scroll.bounds.height > (best?.bounds.height ?? 0) {
                best = scroll
            }
            view.subviews.forEach(walk)
        }
        walk(root)
        guard let best else { return }
        let top = -best.adjustedContentInset.top
        let bottom = max(top, best.contentSize.height - best.bounds.height + best.adjustedContentInset.bottom)
        best.setContentOffset(CGPoint(x: best.contentOffset.x, y: min(top + points, bottom)), animated: false)
    }
    #endif
}

/// `GET /models` is the one request the app makes on its own at launch. A screenshot launch never makes it, with or
/// without a saved key; everything else in the service is the app's own.
private final class OfflineOpenAIService: OpenAIService {
    override func listModels() async throws -> [OpenAIModel] { throw OpenAIServiceError.missingAPIKey }
}

/// ContentView's one modifier: presents the scene `--screenshot-scene` names. Without it the content is untouched.
struct ScreenshotSceneHost: ViewModifier {
    @EnvironmentObject private var viewModel: ChatViewModel
    @State private var sheet: ScreenshotMode.Scene?
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif

    func body(content: Content) -> some View {
        if let scene = ScreenshotMode.scene {
            content
                .task {
                    // After the chat is on screen, so an alert or sheet is not lost to the launch transition.
                    try? await Task.sleep(for: .milliseconds(900))
                    present(scene)
                    #if os(iOS)
                    if let points = ScreenshotMode.scroll {
                        // Twice: a list sizes its rows as they come on screen, so the first pass can fall short.
                        for _ in 0..<2 {
                            try? await Task.sleep(for: .milliseconds(1200))
                            ScreenshotMode.scrollFrontScreen(to: points)
                        }
                    }
                    #endif
                }
                .sheet(item: $sheet) { scene in sheetContent(scene) }
        } else {
            content
        }
    }

    private func present(_ scene: ScreenshotMode.Scene) {
        switch scene {
        case .webSearch:
            break
        case .modelLock:
            // The draft put the cursor in the message box; the keyboard is put away, as after a tap outside it, so the
            // simulator's first-use keyboard tip is not in the picture.
            #if os(iOS)
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            #endif
            // The app's own hold: it builds the alert from the preset, the catalog and the account's model list.
            _ = viewModel.holdSendForModelSwitchIfNeeded(text: ScreenshotScenes.lockDraft, bypassMCPGate: false)
        case .python:
            // The app's own request: the sheet stays up until Run or Don't Run.
            Task { _ = await viewModel.requestPythonRun(ScreenshotScenes.pythonCode) }
        case .requestInspector, .modelPicker:
            sheet = scene
        case .connectors, .decisions, .workbench:
            #if os(macOS)
            openSettings() // the Mac's Settings is its own window; SettingsHomeView opens it on the scene's page
            #else
            sheet = scene
            #endif
        }
    }

    @ViewBuilder private func sheetContent(_ scene: ScreenshotMode.Scene) -> some View {
        switch scene {
        case .requestInspector:
            // As ChatStatusBar presents it.
            RequestInspectorView(userMessage: "Preview")
                .environmentObject(viewModel)
                .macSheetFrame(width: 680, height: 720)
        case .modelPicker:
            // As DynamicModelSelector presents it, with the catalog's models as the account's list.
            NavigationStack {
                ModelPickerView(selectedModel: $viewModel.activePrompt.openAIModel,
                                models: ScreenshotScenes.pickerModels, isOffline: false)
            }
            .macSheetFrame(width: 560, height: 620)
        default:
            // As ContentView presents Settings; SettingsHomeView starts on ScreenshotMode.settingsPath.
            SettingsHomeView()
                .environmentObject(viewModel)
                .macSheetFrame(width: 560, height: 620)
        }
    }
}
#endif
