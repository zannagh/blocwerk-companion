import SwiftUI

/// Project and Favorite, as the web's mark toggles: outlined when off, accent when on. With large text they stand
/// below each other, where half the width has no room for the word.
struct MarkToggles: View {
    let isProject: Bool
    let isFavourite: Bool
    let setProject: (Bool) -> Void
    let setFavourite: (Bool) -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: BWSpace.m)) : AnyLayout(HStackLayout(spacing: BWSpace.l))
        layout {
            toggle("Project", symbol: "flag", isOn: isProject, set: setProject)
            toggle("Favourite", symbol: "star", isOn: isFavourite, set: setFavourite)
        }
    }

    private func toggle(_ title: String, symbol: String, isOn: Bool, set: @escaping (Bool) -> Void) -> some View {
        Button { set(!isOn) } label: {
            Label(title, systemImage: isOn ? "\(symbol).fill" : symbol)
                .bwFont(.button)
                .foregroundStyle(isOn ? Color.bwAccent : .bwTextHeading)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isOn ? Color.bwAccentSoft : .bwBgSurface, in: .rect(cornerRadius: BWRadius.md))
                .overlay {
                    RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(isOn ? Color.bwAccent : .bwBorder)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
