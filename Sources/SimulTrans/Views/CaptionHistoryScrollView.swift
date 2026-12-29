import AppKit
import SwiftUI

/// Native scrolling keeps mouse wheels, trackpads and scrollbar dragging on
/// the same explicit follow policy. SwiftUI scroll phases omit phase-less wheels.
struct CaptionHistoryScrollView: NSViewRepresentable {
    let content: AnyView
    let followsLatest: Bool
    let onUserScroll: () -> Void

    func makeNSView(context: Context) -> CaptionNativeScrollView {
        CaptionNativeScrollView()
    }

    func updateNSView(_ scroll: CaptionNativeScrollView, context: Context) {
        scroll.onUserScroll = onUserScroll
        scroll.followsLatest = followsLatest
        scroll.setContent(content)
    }
}

final class CaptionNativeScrollView: NSScrollView {
    var followsLatest = true
    var onUserScroll: (() -> Void)?
    private let host = NSHostingView(rootView: AnyView(EmptyView()))
    private var content = AnyView(EmptyView())
    private var updatingLayout = false
    private var lastWidth: CGFloat = 0
    /// Where the running scroll animation ends.
    private var glideTarget: CGFloat?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        drawsBackground = false
        hasVerticalScroller = true
        hasHorizontalScroller = false
        autohidesScrollers = true
        let scroller = CaptionScroller()
        scroller.onUserScroll = { [weak self] in self?.pauseFollowing() }
        verticalScroller = scroller
        scrollerStyle = .overlay
        host.sizingOptions = [.intrinsicContentSize]
        documentView = host
        contentView.drawsBackground = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setContent(_ content: AnyView) {
        self.content = content
        updateDocument(animated: lastWidth > 0)
    }

    override func layout() {
        super.layout()
        if abs(contentSize.width - lastWidth) > 0.5 { updateDocument(animated: false) }
    }

    override func scrollWheel(with event: NSEvent) {
        if event.scrollingDeltaY != 0 { pauseFollowing() }
        super.scrollWheel(with: event)
    }

    override func keyDown(with event: NSEvent) {
        if [115, 116, 119, 121, 125, 126].contains(event.keyCode) { pauseFollowing() }
        super.keyDown(with: event)
    }

    private func pauseFollowing() {
        followsLatest = false
        if glideTarget != nil { jump(to: contentView.bounds.origin.y) }
        onUserScroll?()
    }

    private func updateDocument(animated: Bool) {
        guard !updatingLayout else { return }
        updatingLayout = true
        defer { updatingLayout = false }
        let width = max(1, contentSize.width)
        let previousY = contentView.bounds.origin.y
        lastWidth = width
        host.rootView = AnyView(content.frame(width: width, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true))
        host.layoutSubtreeIfNeeded()
        let height = max(contentSize.height, host.fittingSize.height)
        host.setFrameSize(NSSize(width: width, height: height))
        let bottom = max(0, height - contentSize.height)
        if followsLatest, animated, !STMotion.reduced, window?.isVisible == true {
            glide(to: bottom)
        } else {
            jump(to: followsLatest ? bottom : min(previousY, bottom))
        }
    }

    /// New captions push the older ones up smoothly instead of jumping.
    private func glide(to y: CGFloat) {
        guard glideTarget != y else { return }
        guard abs(contentView.bounds.origin.y - y) > 0.5 else { return jump(to: y) }
        glideTarget = y
        NSAnimationContext.runAnimationGroup { context in
            context.duration = STMotion.layoutDuration
            context.timingFunction = STMotion.layoutTimingFunction
            contentView.animator().setBoundsOrigin(NSPoint(x: 0, y: y))
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.glideTarget == y else { return }
                self.glideTarget = nil
                self.reflectScrolledClipView(self.contentView)
            }
        }
    }

    private func jump(to y: CGFloat) {
        if glideTarget != nil {
            glideTarget = nil
            // A zero-length animation replaces the running one.
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0
                contentView.animator().setBoundsOrigin(NSPoint(x: 0, y: y))
            }
        }
        contentView.scroll(to: NSPoint(x: 0, y: y))
        reflectScrolledClipView(contentView)
    }
}

private final class CaptionScroller: NSScroller {
    var onUserScroll: (() -> Void)?
    override func mouseDown(with event: NSEvent) {
        onUserScroll?()
        super.mouseDown(with: event)
    }
}
