import SwiftUI

/// Asked when a grade is tapped in a gym and no session is open there: start one now, in place of the one it names, or add
/// one that is over.
struct GymSessionSheet: View {
    let model: GymSessionModel
    let place: String
    /// Called with the session in this gym, started now or found open.
    let opened: (ClimbingSession) -> Void
    let logPast: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            content
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationBackground(.bwBgSurface)
        .interactiveDismissDisabled(model.isStarting)
        .task { await read() }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text(place)
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if let blocking = model.blocking {
                PastStartCard(session: blocking, isBusy: model.isStarting) {
                    Task {
                        if let started = await model.finishAndStart() {
                            opened(started)
                        }
                    }
                } keep: {
                    model.keepLogging()
                    dismiss()
                }
            } else if model.hasRead {
                Text(Self.note(for: model.elsewhere))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            if model.hasRead, model.blocking == nil {
                Button(model.isStarting ? "Starting..." : model.elsewhere == nil ? "Climbing now" : "End it and start here") {
                    Task {
                        if let started = await model.start() {
                            opened(started)
                        }
                    }
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                Button("Log a past session", action: logPast)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            } else if model.error != nil {
                Button("Try again") { Task { await read() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            } else if model.blocking == nil {
                BWLoadingText()
            }
            Button("Cancel") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        .disabled(model.isStarting)
        .padding(BWSpace.xxxl)
    }

    static func note(for elsewhere: ClimbingSession?) -> String {
        guard let elsewhere else {
            return "Your climbs here belong to a session. Are you climbing now, or was it earlier?"
        }
        return LogByGradeSheet.note(for: elsewhere)
    }

    private func read() async {
        if let here = await model.read() {
            opened(here)
        }
    }
}
