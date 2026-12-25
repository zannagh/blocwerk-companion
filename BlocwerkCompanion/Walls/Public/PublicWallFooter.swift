import SwiftUI

/// What stands below a public wall's page: the way to ask for access, and to report a problem. It never scrolls away, so
/// its text stops growing where it would leave the page no room.
struct PublicWallFooter: View {
    static let largestText = DynamicTypeSize.xxxLarge

    let wallId: UUID

    var body: some View {
        VStack(spacing: 0) {
            RequestAccessBar(wallId: wallId)
            ReportProblemRow()
                .dynamicTypeSize(...Self.largestText)
                .padding(.horizontal, BWSpace.xl)
                .background(.bwBgSurface)
        }
    }
}
