import SwiftUI

/// A setting that is on or off, with what it means under it.
struct WallToggleRow: View {
    let title: String
    let hint: String
    let isOn: Bool
    let set: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Toggle(title, isOn: Binding(get: { isOn }, set: set))
                .toggleStyle(.switch)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            Text(hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }
}
