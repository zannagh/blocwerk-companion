import SwiftUI

/// The names of a gym's pages above them; the current one is underlined.
struct GymPageNames: View {
    let pages: [GymPageTab]
    @Binding var page: GymPageTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(pages) { each in
                let isCurrent = each == page
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { page = each }
                } label: {
                    Text(each.title)
                        .bwFont(.compactButton)
                        .foregroundStyle(isCurrent ? .bwTextHeading : .bwTextSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(isCurrent ? Color.bwAccentFill : .clear).frame(height: 3)
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
                .accessibilityIdentifier("gym-page-\(each.rawValue)")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .background(alignment: .bottom) { Rectangle().fill(Color.bwBorder).frame(height: 1) }
    }
}
