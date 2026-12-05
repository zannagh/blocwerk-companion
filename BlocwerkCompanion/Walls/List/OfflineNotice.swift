import SwiftUI

/// "Offline": what is shown is what this iPhone saved, and how old it is.
struct OfflineNotice: View {
    let savedAt: Date

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Image(systemName: "wifi.slash")
            Text("Offline · showing what this device saved \(RelativeTime.text(savedAt))")
        }
        .bwFont(.small)
        .foregroundStyle(.bwInfoText)
        .padding(.vertical, BWSpace.s)
        .padding(.horizontal, BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwInfoBg, in: .rect(cornerRadius: BWRadius.small))
        .accessibilityElement(children: .combine)
    }
}
