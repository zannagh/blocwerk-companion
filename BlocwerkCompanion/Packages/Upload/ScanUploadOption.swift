import SwiftUI

/// A switch with a line that says what it does.
struct ScanUploadOption: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(title)
                    .bwFont(.body)
                    .foregroundStyle(.bwTextHeading)
                Text(detail)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
