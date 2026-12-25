import SwiftUI

/// One sentence about the wall, with its buttons below it.
struct WallStandingLine<Actions: View>: View {
    let text: String
    let busy: Bool
    let alert: Bool
    @ViewBuilder var actions: Actions

    private var kind: BWNoticeKind {
        alert ? .warning : .info
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                if busy {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityHidden(true)
                }
                Text(text)
                    .bwFont(.small)
                    .foregroundStyle(kind.foreground)
                    .fixedSize(horizontal: false, vertical: true)
            }
            actions
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(kind.background, in: .rect(cornerRadius: BWRadius.card))
    }
}
