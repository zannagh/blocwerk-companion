import SwiftUI

/// A gym's sections, each opening its boulders.
struct GymSectionsList: View {
    let gymId: UUID
    let sections: [GymSection]
    let error: String?

    var body: some View {
        if let error {
            BWNotice(text: error, kind: .danger)
        }
        if !sections.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Sections")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                ForEach(sections) { section in
                    NavigationLink(value: WallRoute.gymSection(gymId: gymId, sectionId: section.id)) { row(section) }
                        .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ section: GymSection) -> some View {
        HStack(spacing: BWSpace.m) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(section.name)
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                Text(Self.facts(of: section))
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if let next = section.nextReset {
                    Text(SettingPlanWords.newOn(next)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                if !section.holdColors.isEmpty {
                    HStack(spacing: BWSpace.xs) {
                        ForEach(section.holdColors, id: \.self) { HoldColorDot(color: $0) }
                    }
                    .accessibilityElement()
                    .accessibilityLabel(section.holdColors.map(SectionColor.name).joined(separator: ", "))
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    static func facts(of section: GymSection) -> String {
        SectionSet.count(section.boulderCount) + (section.lastSet.map { " · last set \(SectionSet.text($0))" } ?? "")
    }
}
