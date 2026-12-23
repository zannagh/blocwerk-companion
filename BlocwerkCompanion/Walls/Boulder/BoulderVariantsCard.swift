import SwiftUI

/// The rest of the boulder's published family, each opening its own page; the parent is marked.
struct BoulderVariantsCard: View {
    let wallId: UUID
    let family: [BouldersDocumentBoulder]
    let parentId: UUID?

    var body: some View {
        if !family.isEmpty {
            BWCard(title: "Variants") {
                ForEach(family) { member in
                    NavigationLink(value: WallRoute.boulder(wallId: wallId, boulderId: member.id)) {
                        row(member)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func row(_ member: BouldersDocumentBoulder) -> some View {
        HStack(spacing: BWSpace.m) {
            Text(member.name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
            if member.id == parentId {
                BWBadge(text: "parent", kind: .info)
            }
            if member.isHistoric {
                BWBadge(text: "historic", kind: .info)
            }
            Spacer(minLength: 0)
            if let grade = LapGrades.label(member.grade, lapGrades: member.lapGrades), !grade.isEmpty {
                BWGradePill(grade: grade)
            }
            Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
        }
        .contentShape(.rect)
    }
}
