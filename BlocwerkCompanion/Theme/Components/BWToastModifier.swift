import SwiftUI

/// A short message in a pill above the bottom edge. It clears itself.
struct BWToastModifier: ViewModifier {
    @Binding var message: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let message {
                    Text(message)
                        .bwFont(.secondary)
                        .foregroundStyle(.white)
                        .padding(.vertical, BWSpace.xl)
                        .padding(.horizontal, BWSpace.xxxl)
                        .background(.bwTopBarBg, in: .capsule)
                        .bwShadow(.lg)
                        .padding(BWSpace.xxl)
                        .transition(
                            reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
                }
            }
            .animation(.timingCurve(0.2, 0, 0, 1, duration: 0.24), value: message)
            .task(id: message) {
                guard let shown = message else {
                    return
                }
                AccessibilityNotification.Announcement(shown).post()
                do {
                    try await Task.sleep(for: .seconds(2.5))
                    message = nil
                } catch {
                    // A newer message replaced this one.
                }
            }
    }
}

extension View {
    func bwToast(_ message: Binding<String?>) -> some View {
        modifier(BWToastModifier(message: message))
    }
}
