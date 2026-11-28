import SwiftUI

/// The web app's "Loading..." line: centred, secondary, with room around it.
struct BWLoadingText: View {
    var body: some View {
        Text("Loading...")
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(48)
    }
}
