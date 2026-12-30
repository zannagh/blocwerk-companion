import SwiftUI

/// What a gym's page says of its setting plan; nothing where no date is set.
struct GymPlanCard: View {
    let gymId: UUID
    let plan: GymSettingPlan

    @State private var showsAll = false

    static let shortest = 3

    var body: some View {
        let coming = plan.coming
        if !coming.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Setting plan")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                ForEach(showsAll ? coming : Array(coming.prefix(Self.shortest))) { section in
                    NavigationLink(value: WallRoute.gymSection(gymId: gymId, sectionId: section.sectionId)) { row(section) }
                        .buttonStyle(.plain)
                }
                if coming.count > Self.shortest {
                    Button(showsAll ? "Show fewer" : "Show all \(coming.count)") { showsAll.toggle() }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
            .bwCard(padding: BWSpace.xl)
        }
    }

    private func row(_ section: SectionPlan) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xxs) {
            Text("\(Self.when(section)) · \(section.name)").bwFont(.itemName).foregroundStyle(.bwTextHeading)
            Text(Self.what(section)).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    static func when(_ section: SectionPlan) -> String {
        section.isBeingSet ? "Today" : section.day.map(SettingPlanWords.day) ?? ""
    }

    static func what(_ section: SectionPlan) -> String {
        let from = SettingPlanWords.from(section.finishBy)
        return section.isBeingSet ? "Being set, \(from)" : from.prefix(1).uppercased() + from.dropFirst()
    }
}
