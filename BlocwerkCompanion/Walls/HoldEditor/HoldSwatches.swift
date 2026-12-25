import SwiftUI

/// The hold colours as round buttons, "No colour" first. Laid out by the row around it.
struct HoldSwatches: View {
    let selected: HoldPaint?
    let pick: (String?) -> Void

    var body: some View {
        swatch(nil)
        ForEach(HoldPalette.all, id: \.key) { colour in
            swatch(colour.key)
        }
    }

    private func swatch(_ key: String?) -> some View {
        let isOn = selected.map { $0.color?.lowercased() == key } ?? false
        return Button { pick(key) } label: {
            Circle()
                .fill(key == nil ? Color.bwBgSurface : HoldPalette.fill(key, alpha: 1))
                .frame(width: 30, height: 30)
                .overlay { Circle().strokeBorder(.bwBorder) }
                .overlay { key == nil ? Image(systemName: "line.diagonal").font(.system(size: 17)).foregroundStyle(.bwTextSecondary) : nil }
                .padding(4)
                .overlay { Circle().strokeBorder(isOn ? Color.bwAccent : .clear, lineWidth: 2) }
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(HoldPalette.displayName(key))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
