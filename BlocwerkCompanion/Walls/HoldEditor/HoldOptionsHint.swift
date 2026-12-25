import SwiftUI

/// What the active tool asks for, in the options row.
struct HoldOptionsHint: View {
    let text: String

    var body: some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
