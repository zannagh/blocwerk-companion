import SwiftUI

/// Lets the page's visitor buttons ask for an account, in a pill above the bottom edge (`BWToastModifier`'s place). It
/// goes by its x, or by itself unless VoiceOver is on.
struct VisitorPillModifier: ViewModifier {
    static let shownFor = Duration.seconds(8)

    let onWall: Bool

    @State private var asked: VisitorAction?
    /// Counts the taps, so that each one starts the time again.
    @State private var asks = 0
    @State private var pageHeight: CGFloat = 0
    @Environment(\.openSignIn) private var openSignIn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    func body(content: Content) -> some View {
        content
            .environment(\.askVisitor) { action in
                asked = action
                asks += 1
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pageHeight = $0 }
            .overlay(alignment: .bottom) {
                if let asked {
                    VisitorPill(
                        text: VisitorAction.text(asked, onWall: onWall), signIn: signIn, close: { self.asked = nil }
                    )
                    .frame(maxHeight: pageHeight * 0.6, alignment: .bottom)
                    .padding(BWSpace.xxl)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
                }
            }
            .animation(.timingCurve(0.2, 0, 0, 1, duration: 0.24), value: asked)
            .task(id: asks) { await show() }
    }

    /// The pill closes first, so that it is not there when the reader comes back.
    private var signIn: (() -> Void)? {
        openSignIn.map { open in
            {
                asked = nil
                open()
            }
        }
    }

    private func show() async {
        guard let asked else {
            return
        }
        AccessibilityNotification.Announcement(VisitorAction.text(asked, onWall: onWall)).post()
        guard !voiceOver else {
            return
        }
        do {
            try await Task.sleep(for: Self.shownFor)
            self.asked = nil
        } catch {
            // A newer tap started the time again.
        }
    }
}

extension View {
    /// `onWall`: a public wall, where its admins let an account in.
    func visitorPill(onWall: Bool) -> some View {
        modifier(VisitorPillModifier(onWall: onWall))
    }
}
