import SwiftUI

/// The web's heat buttons and legend over the wall photo: "Show how often each area is used", and while it is on,
/// "Show counts" and the scale from "Not used" to "Heavily used (max)".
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
                legend
            }
        }
        .padding(BWSpace.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 2) {
            LinearGradient(
                colors: [0, 0.25, 0.5, 0.75, 1].map { value in
                    let (r, g, b, _) = HeatField.colour(value)
                    return Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
                }, startPoint: .leading, endPoint: .trailing)
                .frame(width: 150, height: 6)
                .clipShape(.capsule)
            HStack {
                Text("Not used")
                Spacer(minLength: BWSpace.s)
                Text("Heavily used (\(max))")
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 150)
        }
        .padding(BWSpace.s)
        .background(.black.opacity(0.5), in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Colour scale from not used to heavily used, up to \(max) boulders")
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
