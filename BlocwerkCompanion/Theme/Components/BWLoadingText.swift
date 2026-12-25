import SwiftUI

/// The web app's "Loading..." line: centred, secondary, with room around it.
struct BWLoadingText: View {
    var text = "Loading..."

    var body: some View {
        Text(text)
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(48)
    }
}
