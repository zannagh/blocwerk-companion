import SwiftUI

/// The boulders the last update put in the archive, each with "Review now": revised onto the current holds, it comes back.
struct ArchivedByUpdateCard: View {
    let wallId: UUID
    let boulders: [UpdateArchivedBoulder]

    @State private var showsAll = false
    private static let shown = 3

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(UpdateRunCopy.archivedTitle(boulders.count)).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text(UpdateRunCopy.archivedHint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            ForEach(showsAll ? boulders : Array(boulders.prefix(Self.shown))) { boulder in
                row(boulder)
            }
            if !showsAll, boulders.count > Self.shown {
                Button("Show all \(boulders.count)") { showsAll = true }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwInfoBg, in: .rect(cornerRadius: BWRadius.card))
    }

    /// Name and button beside each other, or below each other where the name is long or the text large.
    private func row(_ boulder: UpdateArchivedBoulder) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) {
                name(boulder).lineLimit(1)
                Spacer(minLength: 0)
                review(boulder)
            }
            VStack(alignment: .leading, spacing: BWSpace.s) {
                name(boulder)
                review(boulder)
            }
        }
    }

    private func name(_ boulder: UpdateArchivedBoulder) -> some View {
        Text(boulder.name).bwFont(.body).foregroundStyle(.bwText)
    }

    private func review(_ boulder: UpdateArchivedBoulder) -> some View {
        NavigationLink(value: WallRoute.editBoulder(wallId: wallId, boulderId: boulder.id)) {
            Text("Review now")
        }
        .buttonStyle(BWSecondaryButtonStyle(compact: true))
        .accessibilityLabel("Review \(boulder.name) now")
    }
}
