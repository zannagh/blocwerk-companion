import SwiftUI

/// "Past session": its start and length, then its climbs. Once the session is added only Done leaves the sheet.
struct PastSessionSheet: View {
    /// Called with the model when the sheet is done or cancelled.
    let close: (PastSessionModel) -> Void
    @State private var model: PastSessionModel

    init(service: any ActivityService, close: @escaping (PastSessionModel) -> Void) {
        self.close = close
        _model = State(initialValue: PastSessionModel(service: service))
    }

    var body: some View {
        ScrollViewReader { proxy in
            page { proxy.scrollTo(GradeLogCard.answer) }
        }
        .presentationDetents([.large])
        .presentationBackground(.bwBg)
        .interactiveDismissDisabled(model.added != nil || model.isAdding)
    }

    private func page(reveal: @escaping () -> Void) -> some View {
        BWPage {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text("Past session")
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                if let session = model.added?.session {
                    Text(Self.times(of: session)).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                }
            }
            if let pad = model.pad {
                climbs(pad, reveal: reveal)
            } else {
                PastSessionForm(model: model)
                Button("Cancel") { close(model) }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                    .disabled(model.isAdding)
            }
        }
    }

    @ViewBuilder
    private func climbs(_ pad: GradeLogModel, reveal: @escaping () -> Void) -> some View {
        GradeLogCard(model: pad, reveal: reveal)
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Logged so far")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            if pad.climbs.isEmpty {
                Text("Nothing yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            ForEach(GradeClimb.summaries(of: pad.climbs), id: \.boulderName) { BoulderSummaryRow(boulder: $0) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        Button("Done") { close(model) }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(pad.isBusy)
    }

    private static func times(of session: ClimbingSession) -> String {
        let start = ActivityFormat.formatted(session.startedAt, "EEE, d MMM yyyy, HH:mm")
        return start + (session.endedAt.map { " – " + ActivityFormat.formatted($0, "HH:mm") } ?? "")
    }
}
