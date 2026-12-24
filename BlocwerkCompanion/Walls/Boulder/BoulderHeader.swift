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
    var marks = GradeMarks()

    @Environment(InstanceStore.self) private var instances
    @Environment(\.wallGates) private var gates
    @Environment(\.isPublicWall) private var isPublicWall
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var members: [WallMember]?

    private var title: some View {
        Text(boulder.name)
            .bwFont(.pageTitle)
            .foregroundStyle(.bwTextHeading)
            .lineLimit(textSize.isAccessibilitySize ? nil : 2)
            .accessibilityAddTraits(.isHeader)
    }

    /// The grade, the reader's result and the edit button.
    @ViewBuilder
    private var besideTitle: some View {
        if let grade = LapGrades.label(boulder.grade, lapGrades: boulder.lapGrades), !grade.isEmpty {
            BWGradePill(grade: grade, isBadge: true)
                .disputeMark(marks.on(grade, boulder: boulder.id, lapGrades: boulder.lapGrades))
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

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            // At the largest text sizes the grade would leave the name a few letters: it goes under the name then.
            if textSize.isAccessibilitySize {
                title
                HStack(spacing: BWSpace.m) { besideTitle }
            } else {
                HStack(spacing: BWSpace.m) {
                    title
                    besideTitle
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
