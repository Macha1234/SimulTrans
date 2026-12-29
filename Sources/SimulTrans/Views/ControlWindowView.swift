import AppKit
import AVFoundation
import SwiftUI

/// The primary product surface: a small glass panel of Control Center style tiles.
/// Idle mode shows the session setup tiles; live mode swaps them for the running caption.
struct ControlWindowView: View {
    @Bindable var appState: AppState
    var onStart: () -> Void
    var onStop: () -> Void
    var onExport: () -> Void
    var onClear: () -> Void
    var onToggleOverlay: () -> Void
    var onOpenSettings: () -> Void
    /// Reports the height the tiles need; the window follows it with the same animation curve.
    var onHeightChange: (CGFloat) -> Void = { _ in }

    /// Off only for measuring the tiles before the window is shown.
    var fillsWindow = true

    @State private var copied = false
    @State private var swapTurns = 0.0
    @State private var showingClearConfirmation = false
    /// Cached so that redrawing (for example while a slider moves) never queries the system.
    @State private var permissionMissing = false

    /// Height of the window's unified title bar; the header is drawn inside it.
    static let headerHeight: CGFloat = 52

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(spacing: 10) {
            if let error = appState.errorMessage {
                errorTile(error)
                    .transition(tileTransition)
            }

            sessionTile

            if !appState.isRunning {
                LazyVGrid(columns: columns, spacing: 10) {
                    audioSourceTile
                    engineTile
                }
                .transition(tileTransition)
            }

            captionsTile

            if !appState.isRunning, let last = appState.transcriptEntries.last {
                latestResultTile(last)
                    .transition(tileTransition)
            }

            primaryButton

            if !appState.isRunning && permissionMissing {
                Text(appState.audioSource == .system
                     ? appState.localizedAppString("Screen Recording permission is required the first time you translate system audio.")
                     : appState.localizedAppString("Microphone permission is required the first time you translate microphone input."))
                    .font(.system(size: 11))
                    .foregroundStyle(STTheme.tertiaryLabel)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
                    .transition(.opacity)
            }
        }
        .animation(STMotion.layout, value: layoutState)
        .padding(.horizontal, STTheme.windowInset)
        .padding(.bottom, STTheme.windowInset)
        .frame(width: STTheme.controlWindowSize.width)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeightChange($0) }
        // The header sits in the title bar row, level with the window buttons.
        .overlay(alignment: .top) {
            header
                .frame(height: Self.headerHeight)
                .offset(y: -Self.headerHeight)
        }
        // The tiles stay pinned to the top while the window grows or shrinks around them.
        // Without the zero minimum, tiles taller than the still-growing window would be centred in it.
        .frame(minHeight: fillsWindow ? 0 : nil, maxHeight: .infinity, alignment: .top)
        .background(STWindowBackdrop())
        .confirmationDialog(appState.localizedAppString("Clear this session?"),
                            isPresented: $showingClearConfirmation) {
            Button(appState.localizedAppString("Clear session"), role: .destructive, action: onClear)
            Button(appState.localizedAppString("Cancel"), role: .cancel) {}
        } message: {
            Text(appState.localizedAppString("This removes the current transcript. Export it first if you want to keep a copy."))
        }
        .preferredColorScheme(appState.appearancePreference.colorScheme)
        .environment(\.locale, appState.appInterfaceLocale)
        .onChange(of: appState.appearancePreference) { _, newValue in
            NSApp.appearance = newValue.nsAppearance
        }
        .task(id: appState.audioSource) { refreshPermissionNote() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshPermissionNote()
        }
        .onChange(of: appState.isRunning) { _, running in
            if !running { refreshPermissionNote() }
        }
    }

    /// Everything that adds, removes or resizes a tile.
    private struct LayoutState: Equatable {
        var running: Bool
        var error: String?
        var hasResult: Bool
        var showsNote: Bool
    }

    private var layoutState: LayoutState {
        LayoutState(running: appState.isRunning, error: appState.errorMessage,
                    hasResult: !appState.transcriptEntries.isEmpty, showsNote: permissionMissing)
    }

    private var tileTransition: AnyTransition {
        .opacity.combined(with: .scale(scale: 0.94))
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            Spacer(minLength: 0)

            HStack(spacing: 5) {
                Circle().fill(statusColor).frame(width: 6, height: 6)
                if appState.isRunning, appState.sessionStartedAt != nil {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("\(statusLabel) · \(AppState.formatElapsed(from: appState.sessionStartedAt, now: context.date))")
                            .monospacedDigit()
                    }
                } else {
                    Text(statusLabel)
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(STTheme.secondaryLabel)
            .lineLimit(1)
            .fixedSize()
            .animation(STMotion.fade, value: appState.sessionPhase)

            // One glass capsule holds the header buttons; with the gear alone it is a circle.
            HStack(spacing: 0) {
                if !appState.transcriptEntries.isEmpty || !appState.currentOriginalText.isEmpty {
                    Menu {
                        Button(appState.localizedAppString("Export transcript"), action: onExport)
                            .disabled(appState.transcriptEntries.isEmpty)
                        Button(appState.localizedAppString("Clear session"), role: .destructive) {
                            showingClearConfirmation = true
                        }
                    } label: {
                        headerIcon("ellipsis")
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .accessibilityLabel(appState.localizedAppString("Export transcript"))
                }

                Button(action: onOpenSettings) {
                    headerIcon("gearshape")
                }
                .buttonStyle(.plain)
                .help(appState.localizedAppString("Settings"))
                .accessibilityLabel(appState.localizedAppString("Settings"))
            }
            .background { STHeaderButtonSurface() }
        }
        .padding(.trailing, STTheme.windowInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func headerIcon(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(STTheme.primaryLabel)
            .frame(width: 30, height: 30)
            .contentShape(Rectangle())
    }

    private var statusLabel: String {
        switch appState.sessionPhase {
        case .starting: return appState.localizedAppString("Starting")
        case .transcribing: return appState.localizedAppString("Live")
        case .listening: return appState.localizedAppString("Listening")
        case .failed: return appState.localizedAppString("Attention")
        case .idle: return appState.localizedAppString("Ready")
        }
    }

    private var statusColor: Color {
        switch appState.sessionPhase {
        case .starting: return .orange
        case .transcribing, .listening: return STTheme.systemGreen
        case .failed: return STTheme.systemRed
        case .idle: return STTheme.tertiaryLabel
        }
    }

    // MARK: - Setup tiles

    /// One surface for both modes: the language choice grows into the live caption.
    private var sessionTile: some View {
        ZStack(alignment: .top) {
            if appState.isRunning {
                liveContent.transition(AnyTransition(.blurReplace))
            } else {
                languageContent.transition(AnyTransition(.blurReplace))
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .background(STTile())
    }

    private var languageContent: some View {
        HStack(spacing: 8) {
            languageMenu(caption: appState.localizedAppString("Source language"),
                         selection: appState.sourceLanguage,
                         alignment: .leading) { appState.sourceLanguage = $0 }

            Button(action: swapLanguages) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(STTheme.accent)
                    .rotationEffect(.degrees(swapTurns * 180))
                    .animation(STMotion.control, value: swapTurns)
                    .frame(width: 32, height: 32)
                    .background(STTheme.accent.opacity(0.12), in: Circle())
            }
            .buttonStyle(STTilePressStyle())
            .help(appState.localizedAppString("Swap languages"))

            languageMenu(caption: appState.localizedAppString("Translate to"),
                         selection: appState.targetLanguage,
                         alignment: .trailing) { appState.targetLanguage = $0 }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func languageMenu(caption: String,
                              selection: Locale.Language,
                              alignment: HorizontalAlignment,
                              onSelect: @escaping (Locale.Language) -> Void) -> some View {
        Menu {
            ForEach(AppState.supportedLanguages) { language in
                Button(AppState.localizedDisplayName(for: language.locale, in: appState.appInterfaceLocale)) {
                    onSelect(language.locale)
                }
            }
        } label: {
            VStack(alignment: alignment, spacing: 2) {
                Text(caption)
                    .font(.system(size: 11))
                    .foregroundStyle(STTheme.secondaryLabel)
                Text(AppState.localizedDisplayName(for: selection, in: appState.appInterfaceLocale))
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(STTheme.primaryLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.opacity)
                    .animation(STMotion.fade, value: selection)
            }
            .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
    }

    private var audioSourceTile: some View {
        Button {
            appState.audioSource = appState.audioSource == .system ? .microphone : .system
        } label: {
            tileLabel(icon: appState.audioSource == .system ? "speaker.wave.2.fill" : "mic.fill",
                      prominent: true,
                      title: appState.audioSource.localizedName(in: appState.appInterfaceLocale),
                      detail: appState.localizedAppString("Audio source"))
        }
        .buttonStyle(STTilePressStyle())
    }

    private var engineTile: some View {
        Menu {
            ForEach(RecognitionEngine.allCases) { engine in
                Button(engine.displayName) { appState.recognitionEngine = engine }
            }
        } label: {
            tileLabel(icon: "waveform",
                      prominent: false,
                      title: appState.recognitionEngine.shortLabel,
                      detail: appState.recognitionEngine == .qwen3ASR1_7B
                          ? "Mini PC"
                          : appState.localizedAppString("This Mac"))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .help(appState.localizedAppString(appState.recognitionEngine.setupHint))
    }

    private func tileLabel(icon: String, prominent: Bool, title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            STTileIcon(systemName: icon, fill: prominent ? STTheme.systemBlue : nil)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(STTheme.primaryLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .contentTransition(.opacity)
                    .animation(STMotion.fade, value: title)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(STTheme.secondaryLabel)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(STTile())
        .contentShape(Rectangle())
    }

    // MARK: - Live tile

    /// Both text blocks always reserve their lines, so the window height stays constant while
    /// captions grow, shrink and reset during a session.
    private var liveContent: some View {
        let waiting = appState.currentOriginalText.isEmpty
        let translating = appState.currentTranslatedText.isEmpty
        return VStack(alignment: .leading, spacing: 6) {
            STStreamingText(text: waiting ? " " : appState.currentOriginalText)
                .font(.system(size: 12))
                .foregroundStyle(STTheme.secondaryLabel)
                .lineLimit(2, reservesSpace: true)
                .truncationMode(.head)

            STStreamingText(text: waiting
                 ? (appState.sessionPhase == .starting
                    ? appState.localizedAppString("Waking the recognition engine…")
                    : appState.localizedAppString("Listening for speech…"))
                 : (translating ? appState.localizedAppString("Translating…") : appState.currentTranslatedText))
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(waiting || translating ? STTheme.tertiaryLabel : STTheme.primaryLabel)
                .lineLimit(3, reservesSpace: true)
                .truncationMode(.head)
                .animation(STMotion.fade, value: waiting || translating)

            HStack(spacing: 8) {
                Text(liveDetail)
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(STTheme.tertiaryLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                STLevelBars(active: appState.sessionPhase != .starting, color: STTheme.systemGreen)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private var liveDetail: String {
        let locale = appState.appInterfaceLocale
        var parts = ["\(AppState.localizedDisplayName(for: appState.sourceLanguage, in: locale)) → \(AppState.localizedDisplayName(for: appState.targetLanguage, in: locale))",
                     appState.recognitionEngine.shortLabel]
        if let milliseconds = appState.lastASRProcessingMilliseconds {
            parts.append("\(milliseconds) ms")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Captions tile

    private var captionsTile: some View {
        VStack(spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    captionToggle
                    layoutPicker.fixedSize()
                }
                VStack(spacing: 10) {
                    captionToggle
                    layoutPicker
                }
            }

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

    private var captionToggle: some View {
        Button(action: onToggleOverlay) {
            HStack(spacing: 10) {
                STTileIcon(systemName: "captions.bubble.fill",
                           fill: appState.overlayVisible ? STTheme.systemGreen : nil)
                VStack(alignment: .leading, spacing: 1) {
                    Text(appState.localizedAppString("Live captions"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(STTheme.primaryLabel)
                        .lineLimit(1)
                    Text(appState.overlayVisible
                         ? appState.localizedAppString("Visible")
                         : appState.localizedAppString("Hidden"))
                        .font(.system(size: 11))
                        .foregroundStyle(STTheme.secondaryLabel)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                        .animation(STMotion.fade, value: appState.overlayVisible)
                }
                .fixedSize()
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(STTilePressStyle())
        .accessibilityAddTraits(appState.overlayVisible ? .isSelected : [])
    }

    private var layoutPicker: some View {
        STCapsulePicker(options: AppState.OverlayLayoutMode.allCases.map {
            ($0, appState.localizedAppString($0.localizationKey))
        }, selection: $appState.overlayLayoutMode)
    }

    // MARK: - Results and recovery

    private func latestResultTile(_ entry: TranscriptEntry) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(appState.localizedAppString("Latest result")) · \(appState.transcriptEntries.count) \(appState.localizedAppString("entries"))")
                    .font(.system(size: 11))
                    .foregroundStyle(STTheme.secondaryLabel)
                Text(entry.translatedText ?? entry.originalText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(STTheme.primaryLabel)
                    .lineLimit(3)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(entry.translatedText ?? entry.originalText, forType: .string)
                copied = true
            } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .contentTransition(.symbolEffect(.replace))
                    .animation(STMotion.control, value: copied)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(STTheme.accent)
                    .frame(width: 28, height: 28)
                    .background(STTheme.accent.opacity(0.12), in: Circle())
            }
            .buttonStyle(STTilePressStyle())
            .task(id: copied) {
                guard copied else { return }
                try? await Task.sleep(for: .seconds(1.4))
                copied = false
            }
            .help(appState.localizedAppString("Copy latest translation"))
            .accessibilityLabel(appState.localizedAppString("Copy latest translation"))
        }
        .padding(12)
        .background(STTile())
    }

    private func errorTile(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(STTheme.danger)
                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.localizedAppString("Needs attention"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(STTheme.primaryLabel)
                    Text(message)
                        .font(.system(size: 12))
                        .foregroundStyle(STTheme.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 6) {
                if !appState.isRunning {
                    pillButton(appState.localizedAppString("Try again"), action: onStart)
                    if appState.recognitionEngine == .qwen3ASR1_7B {
                        pillButton(appState.localizedAppString("Use Apple instead")) {
                            appState.recognitionEngine = .appleSpeech
                            appState.errorMessage = nil
                        }
                    }
                }
                Spacer(minLength: 0)
                pillButton(appState.localizedAppString("Dismiss")) { appState.errorMessage = nil }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(STTile())
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(STTheme.danger.opacity(0.35), lineWidth: 1))
    }

    private func pillButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(STTheme.primaryLabel)
                .padding(.horizontal, 12)
                .frame(height: 26)
                .background(Capsule().fill(STTheme.barTrack))
        }
        .buttonStyle(STTilePressStyle())
    }

    // MARK: - Primary action

    private var primaryButton: some View {
        Button(action: appState.isRunning ? onStop : onStart) {
            HStack(spacing: 8) {
                if appState.sessionPhase == .starting {
                    ProgressView().controlSize(.small).tint(.white)
                } else {
                    Image(systemName: appState.isRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .contentTransition(.symbolEffect(.replace))
                }
                Text(primaryActionLabel)
                    .contentTransition(.opacity)
            }
            .animation(STMotion.control, value: appState.sessionPhase)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(STButtonStyle(appState.isRunning ? .destructive : .primary))
    }

    // MARK: - Helpers

    /// The note only matters until the permission for the chosen source is granted.
    private func refreshPermissionNote() {
        switch appState.audioSource {
        case .system: permissionMissing = !CGPreflightScreenCaptureAccess()
        case .microphone: permissionMissing = AVCaptureDevice.authorizationStatus(for: .audio) != .authorized
        }
    }

    private func swapLanguages() {
        let source = appState.sourceLanguage
        appState.sourceLanguage = appState.targetLanguage
        appState.targetLanguage = source
        swapTurns += 1
    }

    private var primaryActionLabel: String {
        if appState.sessionPhase == .starting { return appState.localizedAppString("Cancel startup") }
        return appState.isRunning
            ? appState.localizedAppString("Stop translation")
            : appState.localizedAppString("Start translation")
    }
}

private struct STHeaderButtonSurface: View {
    var body: some View {
        if #available(macOS 26.0, *), STTheme.usesLiquidGlass {
            Color.clear.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            Capsule().fill(STTheme.barTrack)
        }
    }
}
