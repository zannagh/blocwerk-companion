import SwiftUI

/// The web carousel's dots: one per page, the current one larger and in the accent colour; each one is a button.
struct BWPageDots<Page: Hashable & Identifiable>: View {
    let pages: [Page]
    @Binding var selection: Page
    let title: (Page) -> String

    var body: some View {
        HStack(spacing: BWSpace.m) {
            ForEach(pages) { page in
                let isCurrent = page == selection
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { selection = page }
                } label: {
                    Circle()
                        .fill(isCurrent ? Color.bwAccent : Color.bwTextSecondary.opacity(0.4))
                        .frame(width: isCurrent ? 10 : 7, height: isCurrent ? 10 : 7)
                        .frame(width: 22, height: 28)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title(page))
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
            }
        }
        .padding(.top, BWSpace.xs)
        .animation(.easeOut(duration: 0.18), value: selection)
    }
}
