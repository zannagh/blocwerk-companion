import SwiftUI

/// What came of the last change, in the card it was asked for in.
struct GymSettingsNotice: View {
    let model: GymSettingsModel
    let place: GymSettingsModel.Place

    var body: some View {
        if model.lastPlace == place {
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            if let said = model.said {
                BWNotice(text: said, kind: .success)
            }
        }
    }
}
