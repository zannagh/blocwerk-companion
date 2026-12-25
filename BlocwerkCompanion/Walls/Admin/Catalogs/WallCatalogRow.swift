import SwiftUI

/// One of the wall's own: its name, saved on Return or when the field is left, and Hide or Show.
struct WallCatalogRow: View {
    let entry: WallCatalogEntry
    let change: (WallCatalogChange) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var name: String

    init(entry: WallCatalogEntry, change: @escaping (WallCatalogChange) -> Void) {
        self.entry = entry
        self.change = change
        _name = State(initialValue: entry.name)
    }

    var body: some View {
        // Side by side, very large text leaves the name no room.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(spacing: BWSpace.m))
        layout {
            BWInputField(title: "Name of \(entry.name)", text: $name, onLeave: rename)
                .accessibilityLabel("Name of \(entry.name)")
                .opacity(entry.hidden ? 0.55 : 1)
            // A name still being typed goes along: the field loses its focus while this runs.
            Button(entry.hidden ? "Show" : "Hide") { change(WallCatalogChange(name: newName, hidden: !entry.hidden)) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("\(entry.hidden ? "Show" : "Hide") \(entry.name)")
        }
        .onChange(of: name) { _, typed in
            if typed.count > WallCatalogKind.nameLimit {
                name = String(typed.prefix(WallCatalogKind.nameLimit))
            }
        }
        .onChange(of: entry.name) { _, saved in name = saved }
    }

    /// Nil when the name is as it was.
    private var newName: String? {
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed == entry.name ? nil : typed
    }

    private func rename() {
        if let newName {
            change(WallCatalogChange(name: newName))
        }
    }
}
