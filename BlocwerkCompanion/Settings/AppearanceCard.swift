import SwiftUI

struct AppearanceCard: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        BWCard(title: "Theme") {
            Picker("Theme", selection: Binding(
                get: { settings.appearance },
                set: { settings.setAppearance($0) })
            ) {
                ForEach(AppearancePreference.allCases, id: \.self) { appearance in
                    Text(appearance.title).tag(appearance)
                }
            }
            .pickerStyle(.segmented)
        }
    }
}
