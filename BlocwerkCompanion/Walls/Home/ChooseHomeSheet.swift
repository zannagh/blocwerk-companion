import SwiftUI

/// "Pick a public wall or a gym" of the profile: the same choice, also while there is a home.
struct ChooseHomeSheet: View {
    let model: ChooseHomeModel
    let bar: TabBarState
    let picked: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            BWPage { ChooseHomePicker(model: model, bar: bar) }
                .navigationTitle("Choose your home")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
        }
        .task { await model.load(withGyms: true) }
        .onChange(of: model.saves) {
            picked()
            dismiss()
        }
        // Another place's page would open under the sheet.
        .environment(\.goToWalls, nil)
    }
}
