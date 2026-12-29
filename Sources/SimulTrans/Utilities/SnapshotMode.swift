import AppKit
import SwiftUI

/// Developer aid: `SimulTrans --snapshot out.png [--view control|settings|popover|overlay|onboarding]
/// [--tab general|recognition|languages|overlay|advanced] [--dark] [--live] [--probe]`
/// renders one window to a PNG without showing it, then exits. Liquid Glass cannot be captured this
/// way (the whole view comes out blank), so snapshots draw the flat fallback surfaces instead.
@MainActor
enum SnapshotMode {
    static var outputPath: String? { value(after: "--snapshot") }
    static var viewName: String { value(after: "--view") ?? "control" }
    static var dark: Bool { CommandLine.arguments.contains("--dark") }
    static var live: Bool { CommandLine.arguments.contains("--live") }

    /// `--sequence`: write frames of the main transition of the view to the folder given to --snapshot.
    static var sequence: Bool { CommandLine.arguments.contains("--sequence") }

    static func value(after flag: String) -> String? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    static func fillSampleSession(_ appState: AppState) {
        appState.isRunning = true
        appState.sessionStartedAt = Date().addingTimeInterval(-83)
        appState.recognitionPhase = "partial"
        appState.appendEntry(original: "それでは、本日の発表を始めます。", translated: "那么，开始今天的发表。")
        appState.appendEntry(original: "まず研究の背景から説明します。", translated: "首先从研究背景开始说明。")
        appState.currentOriginalText = "この手法は従来より計算量が少なく"
        appState.currentTranslatedText = "这个方法比以往的计算量更少"
        appState.lastASRProcessingMilliseconds = 240
        appState.lastTranslationMilliseconds = 95
        appState.lastTranslationEngine = "Apple"
    }

    static func hostWindow<Content: View>(_ view: Content, size: CGSize) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentView = NSHostingView(rootView: view)
        return window
    }

    /// Plays start/stop in the control window, or a sentence arriving and finishing in the overlay,
    /// in a window parked off screen, and writes numbered frames.
    static func captureSequence(_ window: NSWindow, to folder: String, appState: AppState) {
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        window.setFrameOrigin(NSPoint(x: -20_000, y: 0))
        window.orderFrontRegardless()
        window.setFrameOrigin(NSPoint(x: -20_000, y: 0))
        let overlay = viewName == "overlay"
        let steps: [@MainActor () -> Void] = overlay ? [
            { appState.currentOriginalText += "、精度も高いです"; appState.currentTranslatedText += "，而且精度也更高。" },
            { appState.appendEntry(original: appState.currentOriginalText, translated: appState.currentTranslatedText)
              appState.currentOriginalText = ""; appState.currentTranslatedText = "" },
            { appState.currentOriginalText = "次に実験の結果"; AudioLevelMeter.feed(0.12) },
            { appState.overlayLayoutMode = appState.overlayLayoutMode == .subtitles ? .bilingual : .subtitles },
        ] : [
            { fillSampleSession(appState); AudioLevelMeter.feed(0.12) },
            { appState.currentTranslatedText += "，而且精度也更高。" },
            { appState.isRunning = false; appState.currentOriginalText = ""; appState.currentTranslatedText = "" },
            { appState.errorMessage = "Sample error" },
        ]
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            for (index, step) in steps.enumerated() {
                step()
                let start = CACurrentMediaTime()
                for frame in 0..<7 {
                    try? await Task.sleep(for: .milliseconds(frame == 6 ? 500 : 45))
                    let elapsed = Int((CACurrentMediaTime() - start) * 1000)
                    try? png(of: window)?.write(to: URL(fileURLWithPath: "\(folder)/\(index)-\(frame)-\(elapsed)ms.png"))
                }
            }
            exit(0)
        }
    }

    /// Captures the whole window frame (traffic lights included) over an opaque backing colour.
    static func capture(_ window: NSWindow, to path: String) {
        guard let frameView = window.contentView?.superview else { exit(1) }
        window.displayIfNeeded()
        let bounds = frameView.bounds
        if CommandLine.arguments.contains("--probe") {
            // Which view receives a click at the header's settings button, and how tall the title bar is.
            let inset = window.contentView?.safeAreaInsets.top ?? 0
            let point = NSPoint(x: bounds.width - STTheme.windowInset - 15, y: bounds.height - inset / 2)
            let hit = frameView.hitTest(point).map { String(describing: type(of: $0)) } ?? "nil"
            print("titlebar inset: \(inset)  gear hit: \(hit)  window: \(bounds.size)")
        }
        guard let png = png(of: window) else { exit(1) }
        try? png.write(to: URL(fileURLWithPath: path))
        exit(0)
    }

    private static func png(of window: NSWindow) -> Data? {
        guard let frameView = window.contentView?.superview else { return nil }
        let bounds = frameView.bounds
        guard let rep = frameView.bitmapImageRepForCachingDisplay(in: bounds) else { return nil }
        frameView.cacheDisplay(in: bounds, to: rep)

        let image = NSImage(size: bounds.size)
        image.lockFocus()
        (dark ? STTheme.Dark.bg : STTheme.Light.bg).setFill()
        bounds.fill()
        rep.draw(in: bounds)
        image.unlockFocus()

        return image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:))?
            .representation(using: .png, properties: [:])
    }
}
