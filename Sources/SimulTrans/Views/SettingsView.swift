import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedTab: Tab

    init(initialTab: Tab = .general) {
        _selectedTab = State(initialValue: initialTab)
    }

    enum Tab: String, CaseIterable, Identifiable {
        case general
        case recognition
        case languages
        case overlay
        case advanced

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .general: return "slider.horizontal.3"
            case .recognition: return "waveform"
            case .languages: return "character.bubble"
            case .overlay: return "rectangle.on.rectangle"
            case .advanced: return "gearshape.2"
            }
        }

        var localizationKey: String {
            switch self {
            case .general: return "General"
            case .recognition: return "Audio & Recognition"
            case .languages: return "Translation"
            case .overlay: return "Overlay"
            case .advanced: return "Advanced"
            }
        }
    }

    var body: some View {
        @Bindable var appState = appState

        VStack(spacing: 10) {
            STCapsulePicker(options: Tab.allCases.map { ($0, appState.localizedAppString($0.localizationKey)) },
                            selection: $selectedTab,
                            height: 28,
                            fontSize: 12)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    switch selectedTab {
                    case .general: generalTiles(appState: appState)
                    case .recognition: recognitionTiles(appState: appState)
                    case .languages: languageTiles(appState: appState)
                    case .overlay: overlayTiles(appState: appState)
                    case .advanced: advancedTiles(appState: appState)
                    }

                    Text("SimulTrans v\(versionString)")
                        .font(.system(size: 11))
                        .foregroundStyle(STTheme.tertiaryLabel)
                        .padding(.top, 4)
                }
                // A new identity per tab: the whole page fades instead of tiles sliding into each other.
                .id(selectedTab)
                .transition(.opacity)
                .animation(STMotion.fade, value: selectedTab)
            }
            .animation(STMotion.fade, value: selectedTab)
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .frame(minWidth: 440, minHeight: 360)
        .background(STWindowBackdrop())
        .preferredColorScheme(appState.appearancePreference.colorScheme)
        .environment(\.locale, appState.appInterfaceLocale)
        .onChange(of: appState.sourceLanguage) { appState.updateTranslationConfig() }
        .onChange(of: appState.targetLanguage) { appState.updateTranslationConfig() }
        .onChange(of: appState.appearancePreference) { _, newValue in
            NSApp.appearance = newValue.nsAppearance
        }
    }

    // MARK: - General

    @ViewBuilder
    private func generalTiles(appState: AppState) -> some View {
        @Bindable var appState = appState

        SettingTile(icon: "globe", title: appState.localizedAppString("App Language")) {
            STCapsuleMenu(title: appState.localizedAppDisplayLanguageName(appState.appDisplayLanguage)) {
                ForEach(AppState.AppDisplayLanguage.allCases) { option in
                    Button(appState.localizedAppDisplayLanguageName(option)) { appState.appDisplayLanguage = option }
                }
            }
        }
        SettingTile(icon: "menubar.rectangle", title: appState.localizedAppString("Show menu bar icon")) {
            SettingSwitch(isOn: $appState.showMenuBarIcon)
        }
        SettingTile(icon: "circle.lefthalf.filled", title: appState.localizedAppString("Theme")) {
            STCapsulePicker(options: AppearancePreference.allCases.map { ($0, $0.label(in: appState.appInterfaceLocale)) },
                            selection: $appState.appearancePreference)
        }
    }

    // MARK: - Audio & Recognition

    @ViewBuilder
    private func recognitionTiles(appState: AppState) -> some View {
        @Bindable var appState = appState

        SettingTile(icon: "speaker.wave.2.fill",
                    title: appState.localizedAppString("Audio source"),
                    hint: appState.localizedAppString("Capture the whole Mac or use a microphone.")) {
            STCapsulePicker(options: AppState.AudioSource.allCases.map {
                ($0, $0.localizedName(in: appState.appInterfaceLocale))
            }, selection: $appState.audioSource)
            .disabled(appState.isRunning)
        }
        SettingTile(icon: "waveform",
                    title: appState.localizedAppString("Recognition engine"),
                    hint: appState.localizedAppString(appState.recognitionEngine.setupHint)) {
            STCapsulePicker(options: RecognitionEngine.allCases.map { ($0, $0.shortLabel) },
                            selection: $appState.recognitionEngine)
                .disabled(appState.isRunning)
        }
        SettingTile(icon: "lock.shield.fill",
                    title: appState.localizedAppString("Processing location"),
                    hint: recognitionPrivacyDescription(appState.recognitionEngine)) {
            SettingValue(text: recognitionLocation(appState.recognitionEngine))
        }
    }

    // MARK: - Languages

    @ViewBuilder
    private func languageTiles(appState: AppState) -> some View {
        @Bindable var appState = appState

        SettingTile(icon: "sparkles",
                    title: appState.localizedAppString("Translation quality"),
                    hint: appState.localizedAppString("Context AI shows an Apple draft first, then improves final subtitles on your Mini PC.")) {
            STCapsulePicker(options: AppState.TranslationMode.allCases.map {
                ($0, appState.localizedAppString($0.localizationKey))
            }, selection: $appState.translationMode)
        }
        SettingTile(icon: "ear",
                    title: appState.localizedAppString("Source language"),
                    hint: appState.localizedAppString("What you expect to hear.")) {
            languageMenu(selection: $appState.sourceLanguage)
        }
        SettingTile(icon: "character.bubble.fill",
                    title: appState.localizedAppString("Translate to"),
                    hint: appState.localizedAppString("Apple Translation runs on-device when the language pair is downloaded.")) {
            languageMenu(selection: $appState.targetLanguage)
        }
    }

    private func languageMenu(selection: Binding<Locale.Language>) -> some View {
        STCapsuleMenu(title: AppState.localizedDisplayName(for: selection.wrappedValue, in: appState.appInterfaceLocale)) {
            ForEach(AppState.supportedLanguages) { language in
                Button(AppState.localizedDisplayName(for: language.locale, in: appState.appInterfaceLocale)) {
                    selection.wrappedValue = language.locale
                }
            }
        }
    }

    // MARK: - Overlay

    @ViewBuilder
    private func overlayTiles(appState: AppState) -> some View {
        @Bindable var appState = appState

        SettingTile(icon: "captions.bubble.fill",
                    title: appState.localizedAppString("Caption layout"),
                    hint: appState.localizedAppString("Choose translation only, bilingual captions or a full transcript.")) {
            STCapsulePicker(options: AppState.OverlayLayoutMode.allCases.map {
                ($0, appState.localizedAppString($0.localizationKey))
            }, selection: $appState.overlayLayoutMode)
        }

        VStack(spacing: 10) {
            STBarSlider(value: $appState.overlayOpacity,
                        range: 0.35...1.0,
                        icon: "circle.lefthalf.filled",
                        title: appState.localizedAppString("Opacity"),
                        valueText: "\(Int((appState.overlayOpacity * 100).rounded()))%")
            STBarSlider(value: Binding(get: { Double(appState.fontSize) },
                                       set: { appState.fontSize = CGFloat($0) }),
                        range: 18...48,
                        icon: "textformat.size",
                        title: appState.localizedAppString("Text size"),
                        valueText: "\(Int(appState.fontSize.rounded()))")
        }
        .padding(12)
        .background(STTile())
    }

    // MARK: - Advanced

    @ViewBuilder
    private func advancedTiles(appState: AppState) -> some View {
        @Bindable var appState = appState

        SettingTile(icon: "cpu",
                    title: appState.localizedAppString("Translation engine"),
                    hint: appState.localizedAppString("Runs locally via Apple Translation.")) {
            SettingValue(text: appState.localizedAppString("On-device"))
        }
        SettingTile(icon: "stethoscope",
                    title: appState.localizedAppString("Show recognition diagnostics"),
                    hint: appState.localizedAppString("Inspect raw and displayed text when recognition behaves unexpectedly.")) {
            SettingSwitch(isOn: $appState.debugPanelExpanded)
        }

        if appState.debugPanelExpanded {
            VStack(alignment: .leading, spacing: 10) {
                if let asr = appState.lastASRProcessingMilliseconds {
                    diagnosticBlock(title: appState.localizedAppString("Last ASR processing"), text: "\(asr) ms")
                }
                if let queue = appState.lastASRQueueMilliseconds {
                    diagnosticBlock(title: appState.localizedAppString("Last ASR queue"), text: "\(queue) ms")
                }
                if let translation = appState.lastTranslationMilliseconds {
                    diagnosticBlock(title: appState.localizedAppString("Last translation"),
                                    text: "\(appState.lastTranslationEngine ?? "—") · \(translation) ms")
                }
                diagnosticBlock(title: appState.localizedAppString("Raw recognizer text"),
                                text: appState.rawRecognitionText)
                diagnosticBlock(title: appState.localizedAppString("Effective text"),
                                text: appState.effectiveRecognitionText)
                diagnosticBlock(title: appState.localizedAppString("Displayed live text"),
                                text: appState.currentOriginalText)
                diagnosticBlock(title: appState.localizedAppString("Current translation"),
                                text: appState.currentTranslatedText)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(STTile())
        }
    }

    private func diagnosticBlock(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(STTheme.secondaryLabel)
            Text(text.isEmpty ? appState.localizedAppString("No data yet") : text)
                .font(STTheme.monoFont(size: 11, weight: .regular))
                .foregroundStyle(text.isEmpty ? STTheme.tertiaryLabel : STTheme.primaryLabel)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func recognitionLocation(_ engine: RecognitionEngine) -> String {
        switch engine {
        case .appleSpeech: return appState.localizedAppString("This Mac")
        case .whisperLargeV3Turbo: return appState.localizedAppString("This Mac · Local model")
        case .qwen3ASR1_7B: return appState.localizedAppString("Mini PC · Private tunnel")
        }
    }

    private func recognitionPrivacyDescription(_ engine: RecognitionEngine) -> String {
        switch engine {
        case .appleSpeech:
            return appState.localizedAppString("Speech recognition stays on this Mac.")
        case .whisperLargeV3Turbo:
            return appState.localizedAppString("Audio is processed by the local Whisper service on this Mac.")
        case .qwen3ASR1_7B:
            return appState.localizedAppString("Audio is sent through your private encrypted tunnel to the Mini PC, not to a cloud provider.")
        }
    }

    private var versionString: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }
}

// MARK: - Setting tiles

/// One setting per tile: round icon, title, optional hint, and its control on the right.
private struct SettingTile<Control: View>: View {
    let icon: String
    let title: String
    var hint: String? = nil
    @ViewBuilder var control: () -> Control

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            STTileIcon(systemName: icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(STTheme.primaryLabel)
                if let hint {
                    Text(hint)
                        .font(.system(size: 11))
                        .foregroundStyle(STTheme.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control().fixedSize()
        }
        .padding(12)
        .background(STTile())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}

private struct SettingSwitch: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle("", isOn: $isOn)
            .toggleStyle(.switch)
            .labelsHidden()
            .tint(STTheme.systemGreen)
    }
}

private struct SettingValue: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(STTheme.primaryLabel)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(Capsule().fill(STTheme.barTrack))
    }
}
