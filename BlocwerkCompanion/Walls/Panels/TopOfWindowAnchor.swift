import SwiftUI
import UIKit

/// The place in the page that `TopOfWindow` keeps its content over. The content is in a view as large as the window, so
/// nothing cuts it at this view's edges.
final class TopOfWindowAnchor: UIView {
    private var content = AnyView(EmptyView())
    private var host: UIHostingController<AnyView>?
    /// Where the content was placed last, in the window.
    private var placedAt = CGRect.null
    private var follower: CADisplayLink?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used from a storyboard")
    }

    func show(_ content: AnyView) {
        self.content = content
        place()
    }

    func takeAway() {
        follower?.invalidate()
        follower = nil
        placedAt = .null
        host?.view.removeFromSuperview()
        host = nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            takeAway()
        } else {
            place()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        place()
    }

    /// The page may move under the content (a notice above it loads): UIKit says nothing to a view whose parents move.
    @objc private func follow() {
        if let window, convert(bounds, to: window) != placedAt {
            place()
        }
    }

    private func place() {
        guard let window, !bounds.isEmpty else {
            return
        }
        let frame = convert(bounds, to: window)
        let placed = AnyView(
            content
                .frame(width: frame.width, height: frame.height)
                .position(x: frame.midX, y: frame.midY))
        placedAt = frame
        let host = host ?? makeHost()
        self.host = host
        if follower == nil {
            // The link keeps its target alive until `takeAway`.
            follower = CADisplayLink(target: self, selector: #selector(follow))
            follower?.add(to: .main, forMode: .common)
        }
        host.rootView = placed
        host.view.frame = window.bounds
        // Last again where something came into the window meanwhile.
        if window.subviews.last !== host.view {
            window.addSubview(host.view)
        }
    }

    private func makeHost() -> UIHostingController<AnyView> {
        let host = UIHostingController(rootView: AnyView(EmptyView()))
        // The window's own coordinates, not those inside the notch and the home indicator.
        host.safeAreaRegions = []
        host.view.backgroundColor = .clear
        host.view.isUserInteractionEnabled = false
        host.view.accessibilityElementsHidden = true
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        return host
    }
}
