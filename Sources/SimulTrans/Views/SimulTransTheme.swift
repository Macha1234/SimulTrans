import AppKit
import SwiftUI

enum STTheme {
    // MARK: - Raw palettes

    enum Light {
        static let bg       = NSColor(srgbRed: 237 / 255, green: 242 / 255, blue: 250 / 255, alpha: 1)
        static let panel    = NSColor(srgbRed: 250 / 255, green: 252 / 255, blue: 255 / 255, alpha: 1)
        static let panelAlt = NSColor(srgbRed: 227 / 255, green: 234 / 255, blue: 246 / 255, alpha: 1)
        static let ink      = NSColor(srgbRed: 23 / 255, green: 33 / 255, blue: 52 / 255, alpha: 1)
        static let accent   = NSColor(srgbRed: 48 / 255, green: 100 / 255, blue: 222 / 255, alpha: 1)
        static let green    = NSColor(srgbRed: 23 / 255, green: 130 / 255, blue: 98 / 255, alpha: 1)
    }

    enum Dark {
        static let bg       = NSColor(srgbRed: 17 / 255, green: 22 / 255, blue: 33 / 255, alpha: 1)
        static let panel    = NSColor(srgbRed: 30 / 255, green: 37 / 255, blue: 51 / 255, alpha: 1)
        static let panelAlt = NSColor(srgbRed: 40 / 255, green: 49 / 255, blue: 66 / 255, alpha: 1)
        static let ink      = NSColor(srgbRed: 242 / 255, green: 246 / 255, blue: 255 / 255, alpha: 1)
        static let accent   = NSColor(srgbRed: 120 / 255, green: 162 / 255, blue: 255 / 255, alpha: 1)
        static let green    = NSColor(srgbRed: 100 / 255, green: 221 / 255, blue: 181 / 255, alpha: 1)
    }

    // MARK: - Adaptive tokens

    static let bg       = adaptive(light: Light.bg,       dark: Dark.bg)
    static let panel    = adaptive(light: Light.panel,    dark: Dark.panel)
    static let panelAlt = adaptive(light: Light.panelAlt, dark: Dark.panelAlt)
    static let ink      = adaptive(light: Light.ink,      dark: Dark.ink)
    static let accent   = adaptive(light: Light.accent,   dark: Dark.accent)
    static let green    = adaptive(light: Light.green,    dark: Dark.green)

    static let inkSecondary = adaptive(light: Light.ink.withAlphaComponent(0.72),
                                       dark:  Dark.ink.withAlphaComponent(0.76))
    static let inkTertiary  = adaptive(light: Light.ink.withAlphaComponent(0.58),
                                       dark:  Dark.ink.withAlphaComponent(0.58))
    static let rule         = adaptive(light: Light.ink.withAlphaComponent(0.10),
                                       dark:  Dark.ink.withAlphaComponent(0.10))

    static let shadow = Color.black.opacity(0.08)

    // Foreground used on top of `accent` (always near-white paper tone)
    static let onAccent = Color.white

    // MARK: - Semantic product tokens

    static let windowBackground = bg
    static let primaryLabel = ink
    static let secondaryLabel = inkSecondary
    static let tertiaryLabel = inkTertiary
    static let separator = rule
    static let liveStatus = green
    static let danger = adaptive(
        light: NSColor(srgbRed: 202 / 255, green: 73 / 255, blue: 73 / 255, alpha: 1),
        dark: NSColor(srgbRed: 240 / 255, green: 113 / 255, blue: 113 / 255, alpha: 1)
    )
    static let overlayBackground = Color(.sRGB, red: 11 / 255, green: 13 / 255, blue: 16 / 255, opacity: 1)
    static let overlayPrimary = Color.white.opacity(0.96)
    static let overlaySecondary = Color.white.opacity(0.78)
    static let overlayTertiary = Color.white.opacity(0.60)
    static let overlayRule = Color.white.opacity(0.10)

    /// Gap between the window edge and the tiles, and between the title bar controls and the edge.
    static let windowInset: CGFloat = 12
    static let controlWindowSize = CGSize(width: 336, height: 400)
    static let overlayWindowSize = CGSize(width: 760, height: 300)
    static let overlayMinSize = CGSize(width: 480, height: 200)
    static let settingsWindowSize = CGSize(width: 480, height: 440)

    // MARK: - Shared glass and typography tokens

    static let glassBorder = adaptive(light: NSColor.white.withAlphaComponent(0.80),
                                      dark: NSColor.white.withAlphaComponent(0.16))
    /// System Liquid Glass on macOS 26 and later; off only while rendering a snapshot.
    @MainActor static let usesLiquidGlass = SnapshotMode.outputPath == nil

    // Control window tiles
    static let tileFill = adaptive(light: NSColor.white.withAlphaComponent(0.62),
                                   dark: NSColor.white.withAlphaComponent(0.09))
    static let barTrack = adaptive(light: NSColor(srgbRed: 60 / 255, green: 70 / 255, blue: 100 / 255, alpha: 0.12),
                                   dark: NSColor.white.withAlphaComponent(0.12))
    static let barFill = adaptive(light: NSColor.white, dark: NSColor.white.withAlphaComponent(0.30))
    static let systemBlue = Color(nsColor: .systemBlue)
    static let systemGreen = Color(nsColor: .systemGreen)
    static let systemRed = Color(nsColor: .systemRed)

    static let glassTint = adaptive(light: Light.panel.withAlphaComponent(0.56),
                                    dark: Dark.bg.withAlphaComponent(0.30))

    static func displayFont(size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }


    static func bodyFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    static func monoFont(size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    // MARK: - Helpers

    /// Build a `Color` that resolves against the surrounding `NSAppearance`,
    /// so SwiftUI views automatically swap palettes when the window appearance
    /// changes (system, or via `AppState.appearancePreference`).
    private static func adaptive(light: NSColor, dark: NSColor) -> Color {
        let dynamic = NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.darkAqua, .aqua])
            return match == .darkAqua ? dark : light
        }
        return Color(nsColor: dynamic)
    }
}

// MARK: - Shared surfaces

struct STWindowBackdrop: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            if reduceTransparency {
                STTheme.windowBackground
            } else {
                STVisualEffectMaterial(material: .underWindowBackground)
                STTheme.glassTint
                LinearGradient(colors: [STTheme.accent.opacity(0.075), .clear,
                                        STTheme.liveStatus.opacity(0.035)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct STVisualEffectMaterial: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
    }
}

struct STBrandMark: View {
    var compact = false
    /// Overrides the logo size; the wordmark scales with it.
    var logoSize: CGFloat?

    @MainActor private static let logoImage: NSImage = {
        if let url = Bundle.appResources.url(forResource: "AppLogo", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSImage(systemSymbolName: "waveform", accessibilityDescription: nil) ?? NSImage()
    }()

    var body: some View {
        let logo = logoSize ?? (compact ? 36 : 44)
        HStack(spacing: logo * 0.24) {
            Image(nsImage: Self.logoImage)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: logo, height: logo)
                .accessibilityHidden(true)
            Text("SimulTrans")
                .font(STTheme.displayFont(size: (logo * 0.48).rounded(), weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(STTheme.primaryLabel)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

enum STButtonVariant { case primary, secondary, quiet, destructive }

struct STButtonStyle: ButtonStyle {
    let variant: STButtonVariant
    var compact: Bool

    init(_ variant: STButtonVariant = .secondary, compact: Bool = false) {
        self.variant = variant
        self.compact = compact
    }

    func makeBody(configuration: Configuration) -> some View {
        STButtonBody(configuration: configuration, variant: variant, compact: compact)
    }
}

private struct STButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let variant: STButtonVariant
    let compact: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    private var filled: Bool { variant == .primary || variant == .destructive }

    var body: some View {
        configuration.label
            .font(.system(size: compact ? 12 : 15, weight: compact ? .medium : .semibold))
            .foregroundStyle(filled ? STTheme.onAccent : STTheme.primaryLabel)
            .padding(.horizontal, compact ? 12 : 18)
            .frame(minHeight: compact ? 28 : 46)
            .background { STButtonBackground(variant: variant, hovering: hovering, raised: !compact) }
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.78 : 1) : 0.42)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .onHover { hovering = $0 }
            .animation(STMotion.control, value: configuration.isPressed)
            .animation(STMotion.fade, value: hovering)
            .animation(STMotion.layout, value: variant)
    }
}

/// Capsule button surfaces: tinted Liquid Glass for the prominent actions, clear glass for the rest.
private struct STButtonBackground: View {
    let variant: STButtonVariant
    let hovering: Bool
    let raised: Bool

    private var tint: Color? {
        switch variant {
        case .primary: return STTheme.systemBlue
        case .destructive: return STTheme.systemRed
        case .secondary, .quiet: return nil
        }
    }

    var body: some View {
        if #available(macOS 26.0, *), STTheme.usesLiquidGlass {
            switch variant {
            case .primary, .destructive:
                Color.clear.glassEffect(.regular.tint(tint).interactive(), in: Capsule())
            case .secondary:
                Color.clear.glassEffect(.regular.interactive(), in: Capsule())
            case .quiet:
                Capsule().fill(hovering ? STTheme.barTrack : Color.clear)
            }
        } else {
            switch variant {
            case .primary, .destructive:
                Capsule().fill(tint ?? STTheme.systemBlue)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
                    .shadow(color: raised ? (tint ?? STTheme.systemBlue).opacity(0.28) : .clear, radius: 5, y: 3)
            case .secondary:
                Capsule().fill(STTheme.barTrack)
            case .quiet:
                Capsule().fill(hovering ? STTheme.barTrack : Color.clear)
            }
        }
    }
}

// MARK: - Tiles (Control Center style)

/// The rounded translucent surface behind every tile.
struct STTile: View {
    var radius: CGFloat = 20

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(macOS 26.0, *), STTheme.usesLiquidGlass {
            // System Liquid Glass: it refracts what is behind and draws its own edge highlight.
            Color.clear.glassEffect(.regular, in: shape)
        } else {
            shape.fill(STTheme.tileFill)
                .overlay(shape.strokeBorder(STTheme.glassBorder, lineWidth: 1))
        }
    }
}

/// A capsule track with a white thumb behind the selected option.
struct STCapsulePicker<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value
    var height: CGFloat = 24
    var fontSize: CGFloat = 11
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let selected = option.0 == selection
                Button {
                    selection = option.0
                } label: {
                    Text(option.1)
                        .font(.system(size: fontSize, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? STTheme.primaryLabel : STTheme.secondaryLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity)
                        .frame(height: height)
                        .matchedGeometryEffect(id: option.0, in: thumb)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        // One thumb that slides between the options.
        .background {
            Capsule().fill(STTheme.barFill)
                .shadow(color: .black.opacity(0.14), radius: 1, y: 1)
                .matchedGeometryEffect(id: selection, in: thumb, isSource: false)
        }
        .animation(STMotion.control, value: selection)
        .padding(2)
        .background(Capsule().fill(STTheme.barTrack))
    }
}

/// A capsule that opens a menu; the label shows the current choice.
struct STCapsuleMenu<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        Menu(content: content) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(STTheme.primaryLabel)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(STTheme.tertiaryLabel)
            }
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(Capsule().fill(STTheme.barTrack))
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

/// A 36-point round icon; filled with a colour when the tile's setting is "on".
struct STTileIcon: View {
    let systemName: String
    var fill: Color?

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(fill == nil ? STTheme.primaryLabel : Color.white)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: 36, height: 36)
            .background(fill ?? STTheme.barTrack, in: Circle())
            .animation(STMotion.control, value: systemName)
            .animation(STMotion.control, value: fill)
    }
}

struct STTilePressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.78 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(STMotion.control, value: configuration.isPressed)
    }
}

/// A thick capsule slider like the Control Center ones: the icon sits inside the thumb end and
/// the current value is shown beside the bar. It moves continuously, with no steps.
struct STBarSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let icon: String
    /// Names the slider for the tooltip and for accessibility.
    let title: String
    let valueText: String

    private let height: CGFloat = 30
    /// Where inside the thumb the drag started, so the fill does not jump to the pointer.
    @State private var grabOffset: CGFloat?

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { proxy in
                let span = range.upperBound - range.lowerBound
                let travel = max(proxy.size.width - height, 1)
                let fraction = min(max((value - range.lowerBound) / span, 0), 1)
                let fillWidth = height + travel * fraction
                ZStack(alignment: .leading) {
                    Capsule().fill(STTheme.barTrack)
                    Capsule().fill(STTheme.barFill)
                        .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
                        .frame(width: fillWidth)
                    // Latin locale keeps symbols such as textformat.size from switching to CJK glyphs.
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                        .environment(\.locale, Locale(identifier: "en"))
                        .foregroundStyle(STTheme.secondaryLabel)
                        .frame(width: height, height: height)
                        .allowsHitTesting(false)
                }
                .scaleEffect(x: 1, y: grabOffset != nil && !STMotion.reduced ? 1.1 : 1)
                .animation(STMotion.control, value: grabOffset != nil)
                .contentShape(Capsule())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        // Pressing anywhere on the round thumb end keeps the pointer's offset inside it;
                        // pressing elsewhere on the bar moves the thumb centre to the pointer.
                        var jumps = false
                        if grabOffset == nil {
                            let distance = drag.startLocation.x - fillWidth
                            jumps = !(distance >= -height && distance <= 0)
                            grabOffset = jumps ? -height / 2 : distance
                        }
                        let end = drag.location.x - (grabOffset ?? 0)
                        let newFraction = min(max((end - height) / travel, 0), 1)
                        // A click elsewhere on the bar glides there; dragging follows the pointer exactly.
                        withAnimation(jumps ? STMotion.control : nil) {
                            value = range.lowerBound + Double(newFraction) * span
                        }
                    }
                    .onEnded { _ in grabOffset = nil })
            }
            .frame(height: height)

            Text(valueText)
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(STTheme.secondaryLabel)
                .lineLimit(1)
                .frame(width: 36, alignment: .trailing)
        }
        .help(title)
        .accessibilityRepresentation {
            Slider(value: $value, in: range) { Text(title) }
                .accessibilityValue(valueText)
        }
    }
}

// MARK: - Appearance preference

enum AppearancePreference: String, CaseIterable, Identifiable {
    case auto
    case light
    case dark

    var id: String { rawValue }

    @MainActor
    func label(in locale: Locale) -> String {
        switch self {
        case .auto:
            return AppState.localizedString("Auto", localizationIdentifier: locale.identifier)
        case .light:
            return AppState.localizedString("Light", localizationIdentifier: locale.identifier)
        case .dark:
            return AppState.localizedString("Dark", localizationIdentifier: locale.identifier)
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .auto:  return nil
        case .light: return .light
        case .dark:  return .dark
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .auto:  return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark:  return NSAppearance(named: .darkAqua)
        }
    }
}
