import SwiftUI

/// The inventory's sort and, with more than one manufacturer, its manufacturer filter.
struct HoldInventoryControls: View {
    @Bindable var model: HoldInventoryModel
    let manufacturers: [String]

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            menu("Sort products", model.sort.title) {
                Picker("Sort products", selection: $model.sort) {
                    ForEach(HoldInventorySort.allCases) { sort in
                        Text(sort.title).tag(sort)
                    }
                }
            }
            if manufacturers.count > 1 {
                menu("Filter by manufacturer", model.manufacturer.isEmpty ? "All manufacturers" : model.manufacturer) {
                    Picker("Filter by manufacturer", selection: $model.manufacturer) {
                        Text("All manufacturers").tag("")
                        ForEach(manufacturers, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    /// A menu whose words wrap and take the height they need: the system's menu picker does not at the large sizes.
    private func menu(_ name: String, _ value: String, @ViewBuilder _ picker: () -> some View) -> some View {
        Menu {
            picker()
        } label: {
            HStack(spacing: BWSpace.s) {
                Text(value).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.up.chevron.down")
            }
            .foregroundStyle(.bwText)
            .frame(minHeight: 44)
        }
        .accessibilityLabel(name)
        .accessibilityValue(value)
    }
}
