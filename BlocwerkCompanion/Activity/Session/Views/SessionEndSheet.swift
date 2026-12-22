import SwiftUI

/// After a session: how hard it was and how good, both optional, and, for Apple Health, about how many attempts.
struct SessionEndSheet: View {
    let finish: SessionFinish
    let service: (any ActivityService)?
    /// The session to ask the attempts of, while "Save to Health" is on and they were not answered yet.
    var attempts: HealthEndedSession? = nil
    var answered: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var model: SessionEndModel?

    var body: some View {
        BWPage {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text("Session ended")
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            HealthSaveBlockedNotice()
            if let attempts {
                HealthAttemptsCard(ended: attempts, done: answered)
            }
            if let model {
                if model.rating != .unsupported {
                    SessionRatingCard(model: model, service: service)
                }
                if model.effort != .unsupported {
                    EffortCard(effort: model.effort, isSaving: model.isSaving, error: model.effortError) {
                        await model.save(effort: $0, to: service)
                    }
                }
            }
            Button(model?.isRated == true ? "Done" : "Skip") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        .presentationDetents([.large])
        .presentationBackground(.bwBg)
        .onAppear {
            model = model ?? finish.activity.map(SessionEndModel.init(activity:))
        }
    }

    private var subtitle: String {
        let minutes = finish.activity.map { ActivityFormat.minutes(Double($0.durationMinutes)) }
        return [finish.session.placeName, minutes].compactMap { $0 }.joined(separator: " · ")
    }
}
