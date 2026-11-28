import SwiftUI

/// A small uppercase-free tag by a name: `draft`, `historic`, `archived`.
struct BWBadge: View {
    let text: String
    var kind = BWNoticeKind.warning

    var body: some View {
        Text(text)
            .bwFont(.overline)
            .textCase(nil)
            .foregroundStyle(kind.foreground)
            .padding(.vertical, BWSpace.xxs)
            .padding(.horizontal, BWSpace.s)
            .background(kind.background, in: .rect(cornerRadius: 4))
    }
}
