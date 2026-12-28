import SwiftUI

/// The web's heat buttons and legend over the wall photo: "Show how often each area is used", and while it is on, the
/// usage colours, then "Show counts" and the scale for the cloud, or the colours' legend.
struct PanelHeatControls: View {
    @Binding var heat: PanelHeat
    let max: Int

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.s) {
                tool("Show how often each area is used", symbol: "plus.magnifyingglass", isActive: heat.isOn) { heat.isOn.toggle() }
                if heat.isOn {
                    if heat.isKnown {
                        tool("Colour each hold by how many boulders use it", symbol: "paintpalette", isActive: heat.showsColours) {
                            heat.wantsColours.toggle()
                        }
                    }
                    if !heat.showsColours {
                        tool("Show how many boulders use each hold", symbol: "number", isActive: heat.showsCounts) {
                            heat.showsCounts.toggle()
                        }
                    }
                }
            }
            if heat.isOn {
                legend
            }
        }
        .padding(BWSpace.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    @ViewBuilder private var legend: some View {
        if heat.showsColours {
            UsageLegend(showsNever: heat.drawsUnused)
                .onGeometryChange(for: CGSize.self) { $0.size } action: { heat.legendSize = $0 }
                // Clear of "Show all holds" at the bottom right.
                .padding(.trailing, 38 + BWSpace.s)
        } else {
            HeatScale(max: max)
        }
    }

    private func tool(_ label: String, symbol: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(isActive ? Color.bwOnAccent : .bwTextHeading)
            .frame(width: 38, height: 38)
            .background(isActive ? Color.bwAccentFill : .bwBgSurface, in: .circle)
            .overlay { Circle().strokeBorder(.bwBorder) }
            .bwShadow(.md)
            .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
