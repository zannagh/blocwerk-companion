import SwiftUI

/// The card around the Health lines, only when there are any.
struct HealthCardChrome: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        if isShown {
            content.bwCard(padding: BWSpace.xxl)
        } else {
            content.frame(height: 0).hidden()
        }
    }
}
