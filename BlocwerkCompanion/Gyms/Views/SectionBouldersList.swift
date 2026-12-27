import SwiftUI

/// A section's boulders under the days they were set, or filtered to a style or hold type under who says so; a row
/// opens the boulder where it has a page.
struct SectionBouldersList: View {
    let gymId: UUID
    let sectionId: UUID
    let boulders: [SectionBoulder]
    let opens: Bool
    var marks = GradeMarks()
    var like: SectionTag?

    var body: some View {
        if let like {
            ForEach(SectionTagGroup.groups(of: boulders, like: like)) { group in
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    heading(group.heading)
                    ForEach(group.boulders) { row($0, climbers: group.climbers(of: $0, like: like)) }
                }
            }
        } else {
            ForEach(SectionSet.sets(of: boulders)) { set in
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    heading(set.day.map { "Set \(SectionSet.text($0))" } ?? "No date")
                    ForEach(set.boulders) { row($0) }
                }
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .bwFont(.overline)
            .foregroundStyle(.bwTextSecondary)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func row(_ boulder: SectionBoulder, climbers: Int = 0) -> some View {
        if opens {
            NavigationLink(value: WallRoute.sectionBoulder(gymId: gymId, sectionId: sectionId, boulderId: boulder.id)) {
                SectionBoulderRow(boulder: boulder, opens: true, marks: marks, climbers: climbers)
            }
            .buttonStyle(.plain)
        } else {
            SectionBoulderRow(boulder: boulder, marks: marks, climbers: climbers)
        }
    }
}
