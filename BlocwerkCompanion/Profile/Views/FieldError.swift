import SwiftUI

/// The sentence under a field whose save failed.
struct FieldError: View {
    let text: String?

    var body: some View {
        if let text {
            Text(text)
                .bwFont(.small)
                .foregroundStyle(.bwDangerText)
        }
    }
}
