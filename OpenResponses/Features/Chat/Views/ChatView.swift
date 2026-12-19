import StoreKit
import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
    @EnvironmentObject private var viewModel: ChatViewModel
    // Observe activity visibility to update the Details panel in real-time
    @ObservedObject private var activityVisibility = ActivityVisibility.shared
    @ObservedObject private var proTip = ProTipService.shared
    @ObservedObject private var proStore = ProStore.shared
    @State private var userInput: String = ""
    @State private var showFilePicker: Bool = false // To present the file importer
    @State private var showImagePicker: Bool = false // To present the image picker
    @State private var showCameraPicker: Bool = false // To present the camera
    @State private var showVectorStoreUpload: Bool = false // To show vector store upload flow
    @State private var showFileManager: Bool = false // To show file manager
    @State private var uploadSuccessMessage: String? = nil // Success message after upload
    @State private var showingVoiceMode: Bool = false // To present Voice Mode
    @FocusState private var inputFocused: Bool  // Focus state for the input field
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            // Playground-style compact status bar
            ChatStatusBar()
                .environmentObject(viewModel)

            // Inline vector store quick toggle (Playground-style)
            // Always show to allow users to select vector stores
            VectorStoreQuickToggle()
                .environmentObject(viewModel)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(uiColor: .systemBackground))
            Divider()

            // Main content
            ScrollViewReader { proxy in
                ScrollView { mainScrollContent }
                .safeAreaInset(edge: .bottom) {
                    bottomInset
                }
                // Shared text and the New Chat shortcut's text land in the message field (3.1).
                .onChange(of: viewModel.composerDraft) { _, draft in
                    takeComposerDraft(draft)
                }
                .onAppear { takeComposerDraft(viewModel.composerDraft) }
                .onChange(of: viewModel.messages.count) { _, _ in
                    // Scroll to the bottom whenever a new message is added
                    if let lastMessage = viewModel.messages.last {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
                // Also scroll when the last message's images change, since we add screenshots without changing count
                .onChange(of: viewModel.messages.last?.images?.count ?? 0) { _, _ in
                    if let lastMessage = viewModel.messages.last {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
                // Scroll smoothly as the streaming assistant message grows in text length
                .onChange(of: viewModel.messages.last?.text?.count ?? 0) { _, _ in
                    if let last = viewModel.messages.last, last.role == .assistant {
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
        #if os(macOS)
        // The Mac attaches through the Open panel over the window, not a sheet.
        .onChange(of: showFilePicker) { _, show in
            guard show else { return }
            showFilePicker = false
            DocumentPicker(selectedFileData: $viewModel.pendingFileData, selectedFilenames: $viewModel.pendingFileNames).present()
        }
        .onChange(of: showImagePicker) { _, show in
            guard show else { return }
            showImagePicker = false
            MacImagePicker.present { images in viewModel.attachImages(images) }
        }
        #else
        .sheet(isPresented: $showFilePicker) {
            Group {
                DocumentPicker(
                    selectedFileData: $viewModel.pendingFileData,
                    selectedFilenames: $viewModel.pendingFileNames
                )
            }
            .macSheetFrame(width: 560, height: 620)
        }
        .sheet(isPresented: $showImagePicker) {
            Group {
                NavigationStack {
                    ImagePickerView { selectedImages in
                        if !selectedImages.isEmpty {
                            viewModel.attachImages(selectedImages)
                        }
                    }
                    .navigationTitle("Select Images")
                    .inlineNavigationTitle()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") {
                                showImagePicker = false
                            }
                        }
                    }
                }
            }
            .macSheetFrame(width: 560, height: 620)
        }
        #endif

        .sheet(item: $viewModel.pendingAIDataSharingConsent) { _ in
            Group {
                AIDataSharingConsentSheet()
                    .environmentObject(viewModel)
            }
            .macSheetFrame(width: 520, height: 600)
        }
        // Ask Before Switching Models: the held message is sent only from "Switch and Send". The binding never
        // clears the request itself, so a button's action always finds it.
        #if os(macOS)
        // On the Mac a SwiftUI alert with four buttons drew three and dropped Cancel (seen in build 70, 2026-12-19),
        // so the Mac shows the same choices in a sheet. Escape or closing the sheet is Cancel.
        .sheet(item: Binding(get: { viewModel.pendingModelSwitch }, set: { if $0 == nil { viewModel.declineModelSwitch() } })) { request in
            ModelSwitchSheet(request: request) { choice in
                switch choice {
                case .keep:
                    userInput = ""
                    inputFocused = false
                    viewModel.keepRetiringModel()
                case .switchAndSend:
                    userInput = ""
                    inputFocused = false
                    viewModel.approveModelSwitch(send: true)
                case .switchOnly: viewModel.approveModelSwitch(send: false)
                case .cancel: viewModel.declineModelSwitch()
                }
            }
        }
        #else
        .alert(
            viewModel.pendingModelSwitch?.title ?? "",
            isPresented: Binding(get: { viewModel.pendingModelSwitch != nil }, set: { _ in }),
            presenting: viewModel.pendingModelSwitch
        ) { request in
            if request.canKeep {
                Button("Keep Using \(request.fromModel)") {
                    userInput = ""
                    inputFocused = false
                    viewModel.keepRetiringModel()
                }
            }
            Button("Switch and Send") {
                userInput = ""
                inputFocused = false
                viewModel.approveModelSwitch(send: true)
            }
            Button("Switch Only") { viewModel.approveModelSwitch(send: false) }
            Button("Cancel", role: .cancel) { viewModel.declineModelSwitch() }
        } message: { request in
            Text(request.message)
        }
        #endif
        // Local Python: dismissing the sheet counts as "Don't Run".
        .sheet(item: $viewModel.pendingPythonRun, onDismiss: { viewModel.resolvePythonRun(approved: false) }) { request in
            PythonRunApprovalSheet(request: request) { approved in viewModel.resolvePythonRun(approved: approved) }
                .macSheetFrame(width: 600, height: 620)
        }
        // Safety approval sheet for computer-use actions
        .sheet(
            isPresented: Binding(
                get: { viewModel.pendingSafetyApproval != nil },
                set: { newValue in if !newValue { viewModel.denySafetyChecks() } }
            )
        ) {
            SafetyApprovalSheet()
                .environmentObject(viewModel)
                .macSheetFrame(width: 560, height: 620)
        }
        .sheet(isPresented: $showCameraPicker) {
            Group {
                if isCameraAvailable() {
                    CameraPickerView { capturedImage in
                        viewModel.attachImages([capturedImage])
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "camera.slash")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("Camera not available")
                            .font(.headline)
                        Text("This device doesn't have a camera or camera access is restricted.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Dismiss") { showCameraPicker = false }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
            }
            .macSheetFrame(width: 560, height: 620)
        }
        .sheet(isPresented: $showVectorStoreUpload) {
            Group {
                VectorStoreSmartUploadView(
                    onUploadComplete: { successCount, failedCount in
                        if successCount > 0 {
                            uploadSuccessMessage = "✅ Successfully uploaded \(successCount) file\(successCount == 1 ? "" : "s") to vector store\(failedCount > 0 ? " (\(failedCount) failed)" : "")"
                        }
                    },
                    onManageVectorStores: {
                        showVectorStoreUpload = false
                        // Small delay to allow smooth sheet transition
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(400))
                            showFileManager = true
                        }
                    }
                )
                    .environmentObject(viewModel)
            }
            .macSheetFrame(width: 560, height: 620)
        }
        .sheet(isPresented: $showFileManager) {
            Group {
                FileManagerView(initialTab: .vectorStores)
                    .environmentObject(viewModel)
            }
            .macSheetFrame(width: 760, height: 640)
        }
        .alert(
            "Upload Complete",
            isPresented: Binding(
                get: { uploadSuccessMessage != nil },
                set: { newValue in if !newValue { uploadSuccessMessage = nil } }
            )
        ) {
            Button("OK") {
                uploadSuccessMessage = nil
            }
        } message: {
            Text(uploadSuccessMessage ?? "")
        }
        .alert(
            "Error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { newValue in if !newValue { viewModel.errorMessage = nil } }
            ),
            actions: {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        }, message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred.")
        })
    }

    // MARK: - Subviews split for compiler performance

    @ViewBuilder
    private var mainScrollContent: some View {
        if viewModel.messages.isEmpty {
            emptyStateView
        } else {
            messagesList
        }
        // At accessibility text sizes the notice runs to six lines; it scrolls with the chat instead of covering it.
        if dynamicTypeSize.isAccessibilitySize {
            aiSafetyNotice
                .padding(.bottom, 8)
        }
    }

    /// Moves text handed over by `ChatViewModel.takeSharedInbox` into the field, replacing what was typed in the
    /// previous chat, and focuses the field.
    private func takeComposerDraft(_ draft: String?) {
        guard let draft else { return }
        userInput = draft
        viewModel.composerDraft = nil
        inputFocused = true
    }

    @ViewBuilder
    private var bottomInset: some View {
        VStack(spacing: 0) {
            activityFeed
            if proTip.isVisible {
                proTipLine
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            inputArea
        }
        .animation(.easeInOut(duration: 0.25), value: proTip.isVisible)
    }

    /// OpenResponses Pro's one line (3.3), shown once on a device after the third clean answer (ProTipService).
    private var proTipLine: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "sparkles")
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text(ProTipService.text(price: proStore.product?.displayPrice))
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button("See Pro") {
                proTip.dismiss()
                proStore.showPaywall(.shortcuts)
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.borderless)
            .accessibilityIdentifier("proTip.open")
            Button {
                proTip.dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Close the Pro note")
            .accessibilityIdentifier("proTip.close")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
        .padding(.bottom, 8)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var activityFeed: some View {
        // Activity feed with toggle button
        VStack(alignment: .leading, spacing: 6) {
            // Activity toggle button on the right
            HStack {
                Spacer()
                ActivityToggleButton()
            }

            // Inline activity details when enabled
            if activityVisibility.isVisible {
                ActivityFeedView(lines: viewModel.activityLines, onClear: {
                    viewModel.clearActivity()
                })
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var inputArea: some View {
        VStack(spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                aiSafetyNotice
            }
            // Playground-style attachment pills (replaces old SelectedImagesView/SelectedFilesView)
            AttachmentPills()
                .environmentObject(viewModel)

            if showingVoiceMode {
                InlineVoiceView(isPresented: $showingVoiceMode)
                    .environmentObject(viewModel)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                inputRow
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: showingVoiceMode)
        .background(.ultraThinMaterial)
    }

    @ViewBuilder
    private var inputRow: some View {
        // Input area at the bottom
        HStack(alignment: .bottom, spacing: 12) {
            if viewModel.isStreaming {
                Button(action: { viewModel.cancelStreaming() }) {
                    Image(systemName: "stop.circle.fill")
                        .font(.title)
                        .foregroundColor(.red)
                }
                .accessibilityConfiguration(
                    label: "Stop streaming",
                    hint: AccessibilityUtils.Hint.stopStreaming,
                    identifier: AccessibilityUtils.Identifier.stopStreamingButton
                )
                .padding(.bottom, 8)
            }

            ChatInputView(
                text: $userInput,
                isFocused: $inputFocused,
                onSend: {
                    // Send action
                    viewModel.sendUserMessage(userInput)
                    // Held by Ask Before Switching Models: the draft stays in the box until the user decides.
                    guard viewModel.pendingModelSwitch == nil else { return }
                    userInput = ""              // Clear the input field
                    inputFocused = false        // Dismiss keyboard
                },
                onSelectPhotos: { showImagePicker = true },
                onSelectFiles: { showFilePicker = true },
                onTakePhoto: { showCameraPicker = true },
                onAudioRecorded: { audioData in
                    Task {
                        guard let text = await viewModel.transcribeVoiceNote(audioData), !text.isEmpty else { return }
                        userInput = userInput.isEmpty ? text : userInput + " " + text
                        inputFocused = true
                    }
                },
                onStartVoiceMode: { showingVoiceMode = true },
                currentModel: viewModel.currentModel()
            )
            .disabled(viewModel.isAwaitingComputerOutput)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }


    @ViewBuilder
    private var aiSafetyNotice: some View {
        Text("AI responses can be inaccurate or outdated. Verify critical details and keep sensitive data out of prompts.")
            .font(.footnote)
            .foregroundStyle(Color.accessibleSecondaryText)
            .growsVerticallyOnIOS()
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.top, 6)
    }

    @ViewBuilder
    private var emptyStateView: some View {
        // Empty state view
        VStack(spacing: 20) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                Text("Welcome to OpenResponses")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Start a conversation with AI using the input field below. Use the attachment button to include files, or access Settings from the toolbar.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            if !viewModel.isConnectedToNetwork {
                Label("No internet connection", systemImage: "wifi.slash")
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.top, 8)
            }
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var messagesList: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(viewModel.messages) { message in
                let isCurrentStreamingAssistant: Bool = viewModel.isStreamingAssistantMessage(message)
                MessageBubbleView(
                    message: message,
                    onDelete: {
                        viewModel.deleteMessage(message)
                    },
                    isStreaming: isCurrentStreamingAssistant,
                    viewModel: viewModel
                )
                .id(message.id)  // Mark each message for scroll reference
            }
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

}
