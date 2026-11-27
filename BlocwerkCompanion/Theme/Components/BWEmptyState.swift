import SwiftUI

/// Centred sentences on a surface, with an optional action below.
struct BWEmptyState<Actions: View>: View {
    var title: String?
    let message: String
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            if let title {
                Text(title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
            }
            Text(message)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            actions
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, BWSpace.xxxl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .bwShadow(.sm)
    }
}

extension BWEmptyState where Actions == EmptyView {
    init(title: String? = nil, message: String) {
        self.init(title: title, message: message) { EmptyView() }
    }
}
