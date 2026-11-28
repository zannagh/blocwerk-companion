import SwiftUI

/// "Zoom lens magnification": how much the long-press magnifier enlarges a wall photo. Kept on this iPhone (the web
/// keeps it in a browser cookie).
struct LensCard: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        BWCard(title: "Zoom lens magnification") {
            Picker("Zoom lens magnification", selection: Binding(
                get: { settings.lensMagnification },
                set: { settings.setLensMagnification($0) })
            ) {
                ForEach(AppSettings.lensDials, id: \.self) { dial in
                    Text("\(dial)×").tag(dial)
                }
            }
            .pickerStyle(.menu)
            .tint(.bwTextHeading)
            Text("How much the long-press magnifier enlarges the wall photo (relative to its original resolution) while viewing a wall or boulder. Currently \(settings.lensMagnification)×.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
