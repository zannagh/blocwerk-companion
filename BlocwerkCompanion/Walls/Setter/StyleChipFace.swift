import SwiftUI

/// The look of a style or hold-type chip, at least 44 points high to tap. A chip of one's own has a check mark in the
/// place of the icon and a thicker edge, and is no other size than without them.
struct StyleChipFace: View {
    let text: String
    let icon: String
    var look = StyleChipLook.off

    var body: some View {
        Label { Text(text).monospacedDigit() } icon: { mark }
            .bwFont(.chip)
            .foregroundStyle(ink)
            .padding(.vertical, BWSpace.m)
            .padding(.horizontal, BWSpace.xl)
            .background(fill, in: .capsule)
            .overlay {
                Capsule().strokeBorder(
                    edge, style: StrokeStyle(lineWidth: look == .mine ? 2 : 1, dash: look == .inferred ? [4, 3] : []))
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
    }

    @ViewBuilder
    private var mark: some View {
        if look == .mine {
            Image(systemName: "checkmark")
                .font(.caption.weight(.bold))
                .frame(width: 16, height: 16)
        } else {
            BrowseIconImage(name: icon, size: 16)
        }
    }

    private var ink: Color {
        switch look {
        case .off: .bwText
        case .on, .inferred, .mine: .bwAccent
        case .filled: .bwOnAccent
        }
    }

    private var fill: Color {
        switch look {
        case .off, .inferred: .bwBgSurface
        case .on, .mine: .bwAccentSoft
        case .filled: .bwAccent
        }
    }

    private var edge: Color {
        look == .off ? .bwBorder : .bwAccent
    }
}
