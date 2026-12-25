import SwiftUI

/// One open finding in the list: the whole line opens it in place and closes it again.
struct LookOverLineView: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?
    let isOpen: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            AdaptiveRow {
                if !isOpen {
                    LookOverThumbnails(finding: finding, wallId: wallId, client: client)
                }
                HStack(spacing: BWSpace.m) {
                    VStack(alignment: .leading, spacing: BWSpace.xxs) {
                        Text(LookOverCardCopy.holdLabel(finding)).bwFont(.button).foregroundStyle(.bwTextHeading)
                        Text(sub).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: isOpen ? "chevron.down" : "chevron.right")
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen ? "Open" : "Closed")
        .accessibilityIdentifier("lookover-line")
    }

    private var sub: String {
        if isOpen {
            return LookOverCardCopy.boulderLine(finding)
        }
        let used = LookOverCardCopy.usedBy(finding.boulders.count)
        guard finding.covered, finding.inMissingSection else {
            return used
        }
        return "Under a new hold · \(used.prefix(1).lowercased())\(used.dropFirst())"
    }
}
