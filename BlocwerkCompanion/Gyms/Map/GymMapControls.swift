import SwiftUI

/// Over the map: the floors by a short name, only with more than one, and the button that opens the filter.
struct GymMapControls: View {
    let model: GymMapModel

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            if model.floors.count > 1 {
                floors
            }
            Spacer(minLength: 0)
            if model.isFilterable {
                GymFilterButton(isSet: model.filter.isSet, action: model.toggleFiltering)
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, BWSpace.l)
    }

    private var floors: some View {
        let short = GymMapWords.floorLabels(model.floors.map(\.name))
        return ScrollView(.horizontal) {
            HStack(spacing: BWSpace.xxs) {
                ForEach(Array(zip(model.floors, short)), id: \.0.id) { floor($0, as: $1) }
            }
            .padding(BWSpace.xxs)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .fixedSize(horizontal: model.floors.count < 5, vertical: true)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
    }

    private func floor(_ floor: GymMapFloor, as short: String) -> some View {
        let isPicked = floor.id == model.floor?.id
        let matches = model.filter.isSet ? model.matching(on: floor) : nil
        return Button {
            model.showFloor(floor.id)
        } label: {
            HStack(spacing: BWSpace.xs) {
                Text(short).bwFont(.compactButton)
                if let matches {
                    Text("\(matches)")
                        .bwFont(.chip)
                        .foregroundStyle(.bwOnAccent)
                        .padding(.horizontal, BWSpace.s)
                        .background(.bwAccentFill, in: .capsule)
                }
            }
            .foregroundStyle(isPicked ? Color.bwBgSurface : .bwTextSecondary)
            .padding(.horizontal, BWSpace.m)
            .frame(minWidth: 44, minHeight: 44)
            .background(isPicked ? Color.bwTextHeading : .clear, in: .rect(cornerRadius: BWRadius.md))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(matches.map { "\(floor.name), \($0) match" } ?? floor.name)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}
