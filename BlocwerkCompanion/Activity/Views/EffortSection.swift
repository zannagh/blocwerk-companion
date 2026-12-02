import SwiftUI

/// The effort card on an activity's page; nothing on an instance without effort ratings, beyond saying so when a
/// save has just found that out.
struct EffortSection: View {
    let effort: ActivityEffort
    let model: ActivityDetailViewModel
    let save: (Int?) async -> Void

    var body: some View {
        if effort != .unsupported {
            EffortCard(effort: effort, isSaving: model.isSavingEffort, error: model.effortError, save: save)
        } else if let error = model.effortError {
            Text(error).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }
}
