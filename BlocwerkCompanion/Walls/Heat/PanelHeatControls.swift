import SwiftUI

/// The web's heat buttons and legend over the wall photo: "Show how often each area is used", and while it is on,
/// "Show counts" and the scale.
struct PanelHeatControls: View {
    @Binding var isOn: Bool
    @Binding var showsCounts: Bool
    let max: Int

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.s) {
                tool("Show how often each area is used", symbol: "plus.magnifyingglass", isActive: isOn) { isOn.toggle() }
                if isOn {
                    tool("Show how many boulders use each hold", symbol: "number", isActive: showsCounts) { showsCounts.toggle() }
                }
            }
            if isOn {
                HeatScale(max: max)
            }
        }
        .padding(BWSpace.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    private func tool(_ label: String, symbol: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(isActive ? Color.bwOnAccent : .bwTextHeading)
            .frame(width: 38, height: 38)
            .background(isActive ? Color.bwAccent : .bwBgSurface, in: .circle)
            .overlay { Circle().strokeBorder(.bwBorder) }
            .bwShadow(.md)
            .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
