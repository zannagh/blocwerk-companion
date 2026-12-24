import SwiftUI

/// One list of names under its title and count; open while it is short.
struct UpdateUndoNames: View {
    let title: String
    let names: [String]

    @State private var isOpen: Bool

    init(title: String, names: [String]) {
        self.title = title
        self.names = names
        _isOpen = State(initialValue: names.count <= 10)
    }

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                ForEach(Array(names.enumerated()), id: \.offset) { _, name in
                    Text("• \(name)").accessibilityLabel(name)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, BWSpace.xs)
        } label: {
            Text("\(title): \(names.count)").multilineTextAlignment(.leading)
        }
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
        .tint(.bwTextSecondary)
    }
}
