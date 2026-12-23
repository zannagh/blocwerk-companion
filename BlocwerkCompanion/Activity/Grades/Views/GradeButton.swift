import SwiftUI

/// One of several to pick: a grade, or a session's length.
struct GradeButton: View {
    let title: String
    let isPicked: Bool
    let pick: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        Button(action: pick) {
            Text(title)
                .bwFont(.button)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(isPicked ? .bwTextHeading : .bwText)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(isPicked ? Color.bwAccentSoft : .bwBgSurface, in: shape)
                .overlay { shape.strokeBorder(isPicked ? Color.bwAccent : .bwBorder, lineWidth: isPicked ? 2 : 1) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}
