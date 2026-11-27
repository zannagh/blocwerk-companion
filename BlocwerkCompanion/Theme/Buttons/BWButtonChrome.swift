import SwiftUI

/// What all text buttons share: the label font and padding.
struct BWButtonChrome<Label: View>: View {
    let compact: Bool
    let fullWidth: Bool
    @ViewBuilder let label: Label

    var body: some View {
        label
            .bwFont(compact ? .compactButton : .button)
            .multilineTextAlignment(.center)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, compact ? BWSpace.l : 13)
            .padding(.horizontal, compact ? BWSpace.xxxl : 24)
            .contentShape(.rect)
    }
}
