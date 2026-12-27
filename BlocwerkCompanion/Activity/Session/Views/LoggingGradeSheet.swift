import SwiftUI

/// The grade pad of a past session being logged: each climb goes into that session.
struct LoggingGradeSheet: View {
    @State private var pad: GradeLogModel

    @Environment(\.dismiss) private var dismiss

    init(session: ClimbingSession, service: any ActivityService, queue: MarkQueue?) {
        _pad = State(initialValue: GradeLogModel(service: service, gymId: session.gymId, sessionId: session.id, queue: queue))
    }

    var body: some View {
        ScrollViewReader { proxy in
            BWPage {
                Text("Add by grade")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                GradeLogCard(model: pad) { proxy.scrollTo(GradeLogCard.answer) }
                Button("Done") { dismiss() }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(pad.isBusy)
            }
        }
        .presentationDetents([.large])
        .presentationBackground(.bwBg)
        .interactiveDismissDisabled(pad.isBusy)
    }
}
