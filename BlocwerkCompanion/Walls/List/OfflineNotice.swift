import SwiftUI

/// "Offline": what is shown is what this iPhone saved, and how old it is.
struct OfflineNotice: View {
    let savedAt: Date

    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?

    private var needsUpdate: Bool {
        contract?.standing == .updateRequired
    }

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Image(systemName: needsUpdate ? "arrow.down.app" : "wifi.slash")
            Text("\(needsUpdate ? "Update the app" : "Offline") · showing what this device saved \(RelativeTime.text(savedAt))")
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
