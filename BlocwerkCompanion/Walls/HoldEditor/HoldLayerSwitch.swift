import SwiftUI

/// A switch of the Layers sheet. A tap anywhere in its row turns it.
struct HoldLayerSwitch: View {
    let title: String
    var count: Int?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: BWSpace.m) {
                Text(title).bwFont(.body).foregroundStyle(.bwTextHeading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let count {
                    Text("\(count)").bwFont(.body).monospacedDigit().foregroundStyle(.bwTextSecondary)
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
            .onTapGesture { isOn.toggle() }
        }
        .tint(.bwAccent)
    }
}
