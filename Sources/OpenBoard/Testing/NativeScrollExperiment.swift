#if TEST_TOOLS
import AppKit
import SwiftUI

/// Diagnostic A/B only. Keep the same SwiftUI content, geometry callbacks and insertion animation;
/// compare changing the native clip origin with issuing a ScrollPosition request every frame.
final class NativeScrollExperiment {
    static let enabled = ProcessInfo.processInfo.environment["APP_DRAG_PROFILE_NATIVE_SCROLL"] == "1"
    static var calls = 0
    weak var scrollView: NSScrollView?

    func scroll(by step: CGFloat) -> Bool? {
        guard let scrollView, let document = scrollView.documentView else { return nil }
        let clip = scrollView.contentView
        var proposed = clip.bounds
        proposed.origin.y += document.isFlipped ? step : -step
        let origin = clip.constrainBoundsRect(proposed).origin
        guard origin != clip.bounds.origin else { return false }
        clip.scroll(to: origin)
        scrollView.reflectScrolledClipView(clip)
        if DragProfile.active { Self.calls += 1 }
        return true
    }
}

struct NativeScrollProbe: NSViewRepresentable {
    let experiment: NativeScrollExperiment
    func makeNSView(context: Context) -> Probe { Probe(experiment: experiment) }
    func updateNSView(_ view: Probe, context: Context) { view.resolve() }

    final class Probe: NSView {
        let experiment: NativeScrollExperiment
        init(experiment: NativeScrollExperiment) {
            self.experiment = experiment
            super.init(frame: .zero)
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); resolve() }
        override func viewDidMoveToSuperview() { super.viewDidMoveToSuperview(); resolve() }
        func resolve() { experiment.scrollView = enclosingScrollView }
    }
}
#endif
