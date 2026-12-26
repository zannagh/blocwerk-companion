import SwiftUI

/// A section's boulders under the days they were set; a row opens the boulder where it has a page.
struct SectionBouldersList: View {
    let gymId: UUID
    let sectionId: UUID
    let boulders: [SectionBoulder]
    let opens: Bool
    var marks = GradeMarks()

    var body: some View {
        ForEach(SectionSet.sets(of: boulders)) { set in
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text(set.day.map { "Set \(SectionSet.text($0))" } ?? "No date")
                    .bwFont(.overline)
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(set.boulders) { row($0) }
            }
        }
    }

    @ViewBuilder
    private func row(_ boulder: SectionBoulder) -> some View {
        if opens {
            NavigationLink(value: WallRoute.sectionBoulder(gymId: gymId, sectionId: sectionId, boulderId: boulder.id)) {
                SectionBoulderRow(boulder: boulder, opens: true, marks: marks)
            }
            .buttonStyle(.plain)
        } else {
            SectionBoulderRow(boulder: boulder, marks: marks)
        }
    }
}
