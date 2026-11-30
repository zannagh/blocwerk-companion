import SwiftUI

/// A notice shown once, with a close button.
struct DismissibleNotice: View {
    let text: String
    var kind = BWNoticeKind.info
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            Text(text)
                .bwFont(.small)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 28, height: 28)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(.vertical, BWSpace.m)
        .padding(.leading, 14)
        .padding(.trailing, BWSpace.s)
        .foregroundStyle(kind.foreground)
        .background(kind.background, in: .rect(cornerRadius: BWRadius.small))
    }
}
