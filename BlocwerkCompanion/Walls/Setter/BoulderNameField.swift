import SwiftUI

/// "Name", with the web's "Random" button that suggests another name not taken on the wall.
struct BoulderNameField: View {
    @Binding var name: String
    let shuffle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Name").bwFont(.small).foregroundStyle(.bwTextSecondary)
            HStack(spacing: BWSpace.m) {
                Button("Random", systemImage: "arrow.clockwise", action: shuffle)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityHint("Suggests another name")
                BWInputField(title: "e.g. Crimpy Traverse", text: $name)
            }
        }
    }
}
