import SwiftUI

/// The wall's name and description, saved together.
struct WallDetailsCard: View {
    let settings: WallSettings
    let save: (String, String?) -> Void

    @State private var name = ""
    @State private var description = ""

    var body: some View {
        BWCard(title: "Wall") {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("Name").bwFont(.small).foregroundStyle(.bwTextSecondary)
                BWInputField(title: "Wall name", text: $name)
            }
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("Description").bwFont(.small).foregroundStyle(.bwTextSecondary)
                BWInputField(title: "Optional", text: $description)
            }
            Button("Save") {
                let text = description.trimmingCharacters(in: .whitespaces)
                save(name.trimmingCharacters(in: .whitespaces), text.isEmpty ? nil : text)
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || !isChanged)
        }
        .onAppear {
            name = settings.name
            description = settings.description ?? ""
        }
    }

    private var isChanged: Bool {
        name != settings.name || description != (settings.description ?? "")
    }
}
