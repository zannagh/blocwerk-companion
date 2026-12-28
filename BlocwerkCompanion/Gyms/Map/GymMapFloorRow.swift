import SwiftUI

/// The floors, only with more than one, and the button that opens the filter.
struct GymMapFloorRow: View {
    let model: GymMapModel

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: BWSpace.m) {
            if model.floors.count > 1 {
                ScrollView(.horizontal) {
                    HStack(spacing: BWSpace.xs) {
                        ForEach(model.floors) { floor($0) }
                    }
                    .padding(BWSpace.xxs)
                }
                .scrollIndicators(.hidden)
                .background(.bwBorderLight, in: .rect(cornerRadius: BWRadius.lg))
            } else {
                Spacer(minLength: 0)
            }
            if model.isFilterable {
                filter
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func floor(_ floor: GymMapFloor) -> some View {
        let isPicked = floor.id == model.floor?.id
        let matches = model.filter.isSet ? model.matching(on: floor) : nil
        return Button {
            model.showFloor(floor.id)
        } label: {
            HStack(spacing: BWSpace.s) {
                Text(floor.name).bwFont(.compactButton)
                if let matches {
                    Text("\(matches)")
                        .bwFont(.chip)
                        .foregroundStyle(.bwOnAccent)
                        .padding(.horizontal, BWSpace.s)
                        .background(.bwAccentFill, in: .capsule)
                }
            }
            .foregroundStyle(isPicked ? Color.bwTextHeading : .bwTextSecondary)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(isPicked ? Color.bwBgSurface : .clear, in: .rect(cornerRadius: BWRadius.md))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(matches.map { "\(floor.name), \($0) match" } ?? floor.name)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    /// With large text the word would leave the floors no room.
    @ViewBuilder
    private var label: some View {
        let label = Label("Filter", systemImage: "line.3.horizontal.decrease")
        if textSize.isAccessibilitySize {
            label.labelStyle(.iconOnly)
        } else {
            label
        }
    }

    private var filter: some View {
        let isSet = model.filter.isSet
        return Button(action: model.toggleFiltering) {
            label
                .bwFont(.compactButton)
                .foregroundStyle(isSet ? Color.bwBgSurface : .bwTextHeading)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(isSet ? Color.bwTextHeading : .bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorder) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSet ? .isSelected : [])
    }
}
