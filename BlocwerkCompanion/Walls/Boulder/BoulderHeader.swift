import SwiftUI

/// The boulder's title row (name, grade, the reader's result, badges) and its byline, setters and creator named as
/// on the web once `boulder-meta` and the wall's members are read.
struct BoulderHeader: View {
    let boulder: BouldersDocumentBoulder
    let mine: MineMarks
    let wallId: UUID
    /// The boulder's `boulder-meta`: its `canEdit` is the rule for the pencil (creator, setter or wall admin); nil when
    /// the instance did not say, and the pencil shows as before (a refused save comes back on the page).
    var meta: BoulderMeta?

    @Environment(InstanceStore.self) private var instances
    @Environment(\.wallGates) private var gates
    @Environment(\.isPublicWall) private var isPublicWall
    @State private var members: [WallMember]?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                Text(boulder.name)
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                if let grade = boulder.grade, !grade.isEmpty {
                    BWGradePill(grade: grade, isBadge: true)
                }
                BoulderMarkIcon(boulderId: boulder.id, mine: mine)
                Spacer(minLength: 0)
                // As on the web: a historic boulder is revised from its notice instead.
                if gates.offersEdit(said: meta?.canEdit, isHistoric: boulder.isHistoric) {
                    NavigationLink(value: WallRoute.editBoulder(wallId: wallId, boulderId: boulder.id)) {
                        Image(systemName: "square.and.pencil")
                    }
                    .buttonStyle(.bwIcon)
                    .accessibilityLabel(boulder.isDraft ? "Edit draft" : "Revise boulder")
                }
            }
            HStack(spacing: BWSpace.s) {
                if boulder.isDraft {
                    BWBadge(text: "draft")
                }
                if boulder.isHistoric {
                    BWBadge(text: "historic", kind: .info)
                }
                if boulder.isArchived {
                    BWBadge(text: "archived", kind: .danger)
                }
                Text("\(BoulderByline.text(setBy: boulder.setBy, meta: meta, members: members)) · \(RelativeTime.date(boulder.createdAt))")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if isPublicWall, boulder.setByHidden == true {
                    BWBadge(text: "hidden", kind: .info)
                }
            }
        }
        .task(id: meta != nil) {
            guard !isPublicWall, meta != nil, members == nil, let service = WallMembersServices.current(instances: instances) else {
                return
            }
            members = try? await service.members(of: wallId)
        }
    }
}
