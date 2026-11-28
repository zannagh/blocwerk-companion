import SwiftUI

/// Project and Favorite, as the web's mark toggles: outlined when off, accent when on.
struct MarkToggles: View {
    let isProject: Bool
    let isFavourite: Bool
    let setProject: (Bool) -> Void
    let setFavourite: (Bool) -> Void

    var body: some View {
        HStack(spacing: BWSpace.l) {
            toggle("Project", symbol: "flag", isOn: isProject, set: setProject)
            toggle("Favorite", symbol: "star", isOn: isFavourite, set: setFavourite)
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
