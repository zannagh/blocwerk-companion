import SwiftUI

/// An inline notice in one of the semantic colours.
struct BWNotice: View {
    let text: String
    var kind = BWNoticeKind.warning

    var body: some View {
        Text(text)
            .bwFont(.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, BWSpace.l)
            .padding(.horizontal, 14)
            .foregroundStyle(kind.foreground)
            .background(kind.background, in: .rect(cornerRadius: BWRadius.small))
    }
}
