import SwiftUI

/// The inventory's sort and, with more than one manufacturer, its manufacturer filter.
struct HoldInventoryControls: View {
    @Bindable var model: HoldInventoryModel
    let manufacturers: [String]

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            Picker("Sort products", selection: $model.sort) {
                ForEach(HoldInventorySort.allCases) { sort in
                    Text(sort.title).tag(sort)
                }
            }
            if manufacturers.count > 1 {
                Picker("Filter by manufacturer", selection: $model.manufacturer) {
                    Text("All manufacturers").tag("")
                    ForEach(manufacturers, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .pickerStyle(.menu)
        .tint(.bwText)
    }
}
