import AppKit
import Observation
import SwiftUI
import os

/// The app's shared motion. Everything here answers an action, new text or real sound; nothing loops
/// on its own, so an idle window costs no drawing.
@MainActor
enum STMotion {
    static var reduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    /// Tiles appearing, leaving and changing size. AppKit window resizing uses the same curve.
    static let layoutDuration: TimeInterval = 0.42
    static var layout: Animation? { reduced ? nil : .timingCurve(0.22, 1, 0.36, 1, duration: layoutDuration) }
    static var layoutTimingFunction: CAMediaTimingFunction { CAMediaTimingFunction(controlPoints: 0.22, 1, 0.36, 1) }

    /// Thumbs, icons and toggles.
    static var control: Animation? { reduced ? nil : .spring(response: 0.32, dampingFraction: 0.82) }
    /// Text and colour changes.
    static var fade: Animation? { reduced ? nil : .easeOut(duration: 0.2) }
    /// Words arriving in a live caption.
    static var stream: Animation? { reduced ? nil : .easeOut(duration: 0.35) }
}

// MARK: - Streaming text

/// Live caption text. Words that arrive start dim and settle; words already on screen do not flicker.
struct STStreamingText: View {
    let text: String
    @State private var produced: Double = 0

    var body: some View {
        Text(text)
            .textRenderer(TailFadeRenderer(shown: produced, target: produced))
            .onChange(of: text) { old, new in
                let kept = zip(old.unicodeScalars, new.unicodeScalars).prefix { $0 == $1 }.count
                let arrived = min(new.unicodeScalars.count - kept, 24)
                guard arrived > 0 else { return }
                withAnimation(STMotion.stream) { produced += Double(arrived) }
            }
    }
}

/// Fades glyphs by their distance from the end, which stays correct when the head is truncated.
private struct TailFadeRenderer: TextRenderer, Animatable {
    var shown: Double
    let target: Double

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        let remaining = target - shown
        guard remaining > 0.01 else {
            for line in layout { context.draw(line) }
            return
        }
        let glyphs = layout.flatMap { line in line.flatMap { run in run.map { $0 } } }
        for (index, glyph) in glyphs.enumerated() {
            let fromEnd = Double(glyphs.count - 1 - index)
            var copy = context
            copy.opacity = min(max(1 + (fromEnd - remaining) / 5, 0.15), 1)
            copy.draw(glyph)
        }
    }
}

// MARK: - Sound level

/// Recent loudness of the captured audio, newest first, each 0...1.
@Observable
@MainActor
final class AudioLevelState {
    static let shared = AudioLevelState()
    static let depth = 5
    fileprivate(set) var history = [Double](repeating: 0, count: depth)

    func reset() {
        AudioLevelMeter.clear()
        history = [Double](repeating: 0, count: Self.depth)
    }
}

/// Collects levels on the audio threads and publishes at most 12 times a second, and not in silence.
enum AudioLevelMeter {
    private struct State {
        var peak: Float = 0
        var publishedAt: CFTimeInterval = 0
        var history = [Double](repeating: 0, count: 5)
    }
    private static let state = OSAllocatedUnfairLock(initialState: State())

    static func feed(_ rms: Float) {
        let history: [Double]? = state.withLock { state in
            state.peak = max(state.peak, rms)
            let now = CACurrentMediaTime()
            guard now - state.publishedAt >= 0.08 else { return nil }
            state.publishedAt = now
            // -48 dB is room noise, -14 dB is loud speech.
            let decibels = 20 * log10(Double(max(state.peak, 0.000_01)))
            state.peak = 0
            let level = (min(max((decibels + 48) / 34, 0), 1) * 16).rounded() / 16
            let wasSilent = state.history.allSatisfy { $0 == 0 }
            state.history = [level] + state.history.dropLast()
            return wasSilent && level == 0 ? nil : state.history
        }
        guard let history else { return }
        DispatchQueue.main.async { AudioLevelState.shared.history = history }
    }

    static func clear() {
        state.withLock { $0 = State() }
    }
}

/// Bars driven by the captured sound: the newest level is in the middle and moves outwards.
/// Flat dots mean the app is running but no sound is reaching it.
struct STLevelBars: View {
    let active: Bool
    var height: CGFloat = 14
    var barWidth: CGFloat = 2.5
    var color: Color = STTheme.liveStatus
    var idleColor: Color = STTheme.tertiaryLabel

    var body: some View {
        let history = AudioLevelState.shared.history
        let depth = AudioLevelState.depth
        HStack(spacing: barWidth * 0.8) {
            ForEach(0..<(depth * 2 - 1), id: \.self) { index in
                let distance = abs(index - (depth - 1))
                let level = active ? history[distance] * (1 - Double(distance) * 0.13) : 0
                Capsule()
                    .fill(active ? color : idleColor)
                    .frame(width: barWidth, height: barWidth + (height - barWidth) * level)
            }
        }
        .frame(height: height)
        .animation(STMotion.reduced ? nil : .easeOut(duration: 0.14), value: history)
        .animation(STMotion.fade, value: active)
        .accessibilityHidden(true)
    }
}
