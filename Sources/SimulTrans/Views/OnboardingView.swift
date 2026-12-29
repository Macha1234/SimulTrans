import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    let permissions: PermissionManager
    var onContinue: () -> Void
    var onSkip: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            masthead

            permissionTile(icon: "rectangle.inset.filled.and.person.filled",
                           titleKey: "Screen recording",
                           subKey: "Needed to capture system audio from meetings, webinars, and livestreams.",
                           status: permissions.screenRecording,
                           onGrant: permissions.requestScreenRecording)
            permissionTile(icon: "mic.fill",
                           titleKey: "Microphone",
                           subKey: "Optional. Only if you plan to translate a live conversation in the room.",
                           status: permissions.microphone,
                           onGrant: permissions.requestMicrophone)
            permissionTile(icon: "waveform",
                           titleKey: "Speech recognition",
                           subKey: "Apple's on-device speech engine powers transcription.",
                           status: permissions.speechRecognition,
                           onGrant: permissions.requestSpeechRecognition)

            Spacer(minLength: 4)

            Button(action: onContinue) {
                Text("Continue →", bundle: .appResources).frame(maxWidth: .infinity)
            }
            .buttonStyle(STButtonStyle(.primary))

            Button(action: onSkip) {
                Text("Skip for now", bundle: .appResources)
            }
            .buttonStyle(STButtonStyle(.quiet, compact: true))
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .frame(minWidth: 420, minHeight: 540)
        .background(STWindowBackdrop())
        .preferredColorScheme(appState.appearancePreference.colorScheme)
        .environment(\.locale, appState.appInterfaceLocale)
        .onAppear { permissions.refresh() }
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 8) {
            STBrandMark(compact: true, logoSize: 28)
                .padding(.bottom, 6)

            Text("We need a little\naccess before we begin.", bundle: .appResources)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(STTheme.primaryLabel)
                .fixedSize(horizontal: false, vertical: true)

            Text("Choose the permissions for your audio source. You can change access at any time in System Settings.", bundle: .appResources)
                .font(.system(size: 12))
                .foregroundStyle(STTheme.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
    }

    private func permissionTile(icon: String,
                                titleKey: LocalizedStringKey,
                                subKey: LocalizedStringKey,
                                status: PermissionManager.Status,
                                onGrant: @escaping () -> Void) -> some View {
        HStack(alignment: .center, spacing: 10) {
            STTileIcon(systemName: icon, fill: status.isGranted ? STTheme.systemGreen : nil)

            VStack(alignment: .leading, spacing: 2) {
                Text(titleKey, bundle: .appResources)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(STTheme.primaryLabel)
                Text(subKey, bundle: .appResources)
                    .font(.system(size: 11))
                    .foregroundStyle(STTheme.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            statusChip(status: status, onGrant: onGrant)
                .fixedSize()
        }
        .padding(12)
        .background(STTile())
    }

    @ViewBuilder
    private func statusChip(status: PermissionManager.Status,
                            onGrant: @escaping () -> Void) -> some View {
        switch status {
        case .granted:
            Label {
                Text("Granted", bundle: .appResources)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(STTheme.secondaryLabel)
        case .denied:
            Button(action: openPrivacySettings) {
                Label {
                    Text("Open Settings", bundle: .appResources)
                } icon: {
                    Image(systemName: "arrow.up.right")
                }
            }
            .buttonStyle(STButtonStyle(.secondary, compact: true))
        case .notDetermined:
            Button(action: onGrant) {
                Text("Grant", bundle: .appResources)
            }
            .buttonStyle(STButtonStyle(.primary, compact: true))
        }
    }

    private func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
            NSWorkspace.shared.open(url)
        }
    }
}
