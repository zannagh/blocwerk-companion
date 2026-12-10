import SwiftUI

/// The web's profile tabs: pills, the chosen one filled.
struct ProfileTabChips: View {
    let sections: [ProfileSection]
    @Binding var selection: ProfileSection

    var body: some View {
        HStack(spacing: BWSpace.m) {
            ForEach(sections) { section in
                let isSelected = section == selection
                Button { selection = section } label: {
                    Text(section.title)
                        .font(.system(size: 13.6, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : .bwTextSecondary)
                        .padding(.vertical, 9)
                        .padding(.horizontal, BWSpace.xl)
                        .background(isSelected ? Color.bwSecondaryTint : .bwBgSurface, in: .capsule)
                        .overlay { Capsule().strokeBorder(isSelected ? Color.clear : .bwBorder) }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
    }
}
