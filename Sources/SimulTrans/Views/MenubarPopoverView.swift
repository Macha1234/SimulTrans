import SwiftUI

/// Fast daily control surface: one status, one route and one primary action.
struct MenubarPopoverView: View {
    @Environment(AppState.self) private var appState
    var onToggle: () -> Void
    var onToggleOverlay: () -> Void
    var onOpenWindow: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            header
            routeTile
            latestCaption
            Spacer(minLength: 0)
            actionArea
        }
        .animation(STMotion.fade, value: appState.sessionPhase)
        .animation(STMotion.fade, value: appState.overlayVisible)
        .padding(12)
        .frame(width: 320, height: 330)
        .background(STWindowBackdrop())
        .preferredColorScheme(appState.appearancePreference.colorScheme)
        .environment(\.locale, appState.appInterfaceLocale)
    }

    private var header: some View {
        HStack(spacing: 8) {
            STBrandMark(compact: true, logoSize: 24)
            Spacer()
            HStack(spacing: 5) {
                Circle()
                    .fill(appState.isRunning ? STTheme.systemGreen : STTheme.tertiaryLabel)
                    .frame(width: 6, height: 6)
                if appState.isRunning, appState.sessionStartedAt != nil {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("\(statusText) · \(AppState.formatElapsed(from: appState.sessionStartedAt, now: context.date))")
                            .monospacedDigit()
                    }
                } else {
                    Text(statusText)
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(STTheme.secondaryLabel)
        }
        .padding(.horizontal, 4)
        .frame(height: 28)
    }

    private var routeTile: some View {
        HStack(spacing: 8) {
            languageColumn(caption: appState.localizedAppString("Source language"),
                           language: appState.sourceLanguage,
                           alignment: .leading)
            Image(systemName: "arrow.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(STTheme.tertiaryLabel)
            languageColumn(caption: appState.localizedAppString("Translate to"),
                           language: appState.targetLanguage,
                           alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(STTile())
    }

    private func languageColumn(caption: String, language: Locale.Language, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(caption)
                .font(.system(size: 11))
                .foregroundStyle(STTheme.secondaryLabel)
            Text(languageName(for: language))
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(STTheme.primaryLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }

    private var latestCaption: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(appState.localizedAppString("Latest caption"))
                .font(.system(size: 11))
                .foregroundStyle(STTheme.secondaryLabel)

            if let caption = latestTranslation, !caption.isEmpty {
                STStreamingText(text: caption)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(STTheme.primaryLabel)
                    .lineLimit(3)
            } else {
                Text(appState.isRunning
                     ? appState.localizedAppString("Listening for speech…")
                     : appState.localizedAppString("Start a session to see live captions here."))
                    .font(.system(size: 13))
                    .foregroundStyle(STTheme.tertiaryLabel)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(STTile())
    }

    private var actionArea: some View {
        VStack(spacing: 8) {
            Button(action: onToggle) {
                Label(primaryActionLabel,
                      systemImage: appState.isRunning ? "stop.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(STButtonStyle(appState.isRunning ? .destructive : .primary))

            HStack(spacing: 8) {
                Button(action: onToggleOverlay) {
                    Label(appState.overlayVisible
                          ? appState.localizedAppString("Hide captions")
                          : appState.localizedAppString("Show captions"),
                          systemImage: appState.overlayVisible ? "eye.slash" : "eye")
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(STButtonStyle(.secondary, compact: true))

                Button(action: onOpenWindow) {
                    Label(appState.localizedAppString("Open Control Center"), systemImage: "arrow.up.right.square")
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(STButtonStyle(.secondary, compact: true))
            }
        }
    }

    private var latestTranslation: String? {
        if !appState.currentTranslatedText.isEmpty { return appState.currentTranslatedText }
        return appState.transcriptEntries.last?.translatedText
    }

    private var statusText: String {
        switch appState.sessionPhase {
        case .starting: return appState.localizedAppString("Starting")
        case .listening: return appState.localizedAppString("Listening")
        case .transcribing: return appState.localizedAppString("Live")
        case .failed: return appState.localizedAppString("Attention")
        case .idle: return appState.localizedAppString("Ready")
        }
    }

    private var primaryActionLabel: String {
        if appState.sessionPhase == .starting { return appState.localizedAppString("Cancel startup") }
        return appState.isRunning
            ? appState.localizedAppString("Stop translation")
            : appState.localizedAppString("Start translation")
    }

    private func languageName(for selection: Locale.Language) -> String {
        AppState.localizedDisplayName(for: selection, in: appState.appInterfaceLocale)
    }
}
