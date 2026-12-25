import SwiftUI

/// What stands below a public wall's page: the way to ask for access, and to report a problem.
struct PublicWallFooter: View {
    let wallId: UUID

    var body: some View {
        VStack(spacing: 0) {
            RequestAccessBar(wallId: wallId)
            ReportProblemRow()
                .padding(.horizontal, BWSpace.xl)
                .background(.bwBgSurface)
        }
    }
}
