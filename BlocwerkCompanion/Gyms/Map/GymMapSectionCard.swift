import SwiftUI

/// One section in the list: its age, name, boulders and colours. A tap opens it in the list's place, or beside the map.
struct GymMapSectionCard: View {
    let model: GymMapModel
    let section: GymSection

    var body: some View {
        let left = model.standing(in: section.id).filter(model.matcher())
        let colors = model.filter.isSet
            ? section.holdColors.filter { key in left.contains { $0.holdColor == key } } : section.holdColors
        Button {
            model.open(section.id, inList: !model.isBeside)
        } label: {
            HStack(alignment: .top, spacing: BWSpace.xl) {
                GymMapAgeDot(age: model.age(of: section))
                    .padding(.top, BWSpace.xxs)
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(section.name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                    Text(model.meta(section)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    if let next = section.nextReset {
                        Text(SettingPlanWords.newOn(next)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                    if !colors.isEmpty {
                        HStack(spacing: BWSpace.xs) {
                            ForEach(colors, id: \.self) { HoldColorDot(color: $0) }
                        }
                        .accessibilityElement()
                        .accessibilityLabel(colors.map(SectionColor.name).joined(separator: ", "))
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(BWSpace.xl)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .opacity(model.filter.isSet && left.isEmpty ? 0.55 : 1)
    }
}
