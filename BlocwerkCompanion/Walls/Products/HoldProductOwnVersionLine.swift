import SwiftUI

/// One small line where the wall shows its own version of a product. The documents do not say so, so it is asked
/// when the line first comes on screen; without an answer there is none.
struct HoldProductOwnVersionLine: View {
    let productId: UUID
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?
    @State private var isOwn = false

    var body: some View {
        Group {
            if isOwn {
                Text(HoldProductText.ownVersion).bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else {
                Color.clear.frame(height: 0).accessibilityHidden(true)
            }
        }
        .task(id: question) {
            guard let source else {
                return
            }
            isOwn = await HoldProductOwnVersions.shared.shows(
                productId, wallId: wallId, source: source, served: contract?.served)
        }
    }

    /// Changes whenever the answer may have: another product, forgotten answers, the instance saying what it serves.
    private var question: String {
        let age = HoldProductOwnVersions.shared.ages[wallId] ?? 0
        return "\(productId) \(age) \(contract?.served?.showsWallProducts == true)"
    }
}
