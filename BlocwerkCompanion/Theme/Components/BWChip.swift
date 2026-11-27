import SwiftUI

struct BWChip: View {
    let text: String
    var kind = BWNoticeKind.accent

    var body: some View {
        Text(text)
            .bwFont(.chip)
            .padding(.vertical, BWSpace.xs)
            .padding(.horizontal, BWSpace.l)
            .foregroundStyle(kind.foreground)
            .background(kind.background, in: .capsule)
    }
}
