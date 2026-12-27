import SwiftUI

/// "Past session": its start and length, then its climbs. Once the session is added only Done leaves the sheet.
struct PastSessionSheet: View {
    /// Called with the model when the sheet is done or cancelled.
    let close: (PastSessionModel) -> Void
    /// Called with the session the instance opened for logging, before the sheet closes.
    let opened: (ClimbingSession) -> Void
    /// The gym's name; nil in no place.
    private let place: String?
    private let gyms: (any GymService)?
    @State private var flow: PastFlowModel
    @Environment(\.prefersFontGrades) private var prefersFont

    init(
        service: any ActivityService, gymId: UUID? = nil, place: String? = nil, pick: String? = nil, queue: MarkQueue? = nil,
        gyms: (any GymService)? = nil, timeZone: TimeZone = .current, times: (start: Date, minutes: Int)? = nil,
        opened: @escaping (ClimbingSession) -> Void = { _ in },
        close: @escaping (PastSessionModel) -> Void
    ) {
        self.close = close
        self.opened = opened
        self.place = place
        self.gyms = gyms
        _flow = State(initialValue: PastFlowModel(
                service: service, gymId: gymId, pick: pick, queue: queue, gyms: gyms, timeZone: timeZone, times: times))
    }

    private var model: PastSessionModel { flow.model }

    var body: some View {
        ScrollViewReader { proxy in
            page { proxy.scrollTo(GradeLogCard.answer) }
        }
        .presentationDetents([.large])
        .presentationBackground(.bwBg)
        // What is picked is not swiped away: Cancel drops it.
        .interactiveDismissDisabled(model.added != nil || model.isAdding || flow.isBusy || !model.picks.isEmpty)
        .onChange(of: flow.opened) {
            if let session = flow.opened {
                opened(session)
                close(model)
            }
        }
    }

    private func page(reveal: @escaping () -> Void) -> some View {
        BWPage {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text("Past session")
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                if let place {
                    Text(place).bwFont(.secondary).foregroundStyle(.bwText)
                }
                if let session = model.added?.session {
                    Text(Self.times(of: session)).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                }
            }
            if let pad = model.pad {
                climbs(pad, reveal: reveal)
            } else {
                PastFlowSteps(flow: flow, gyms: gyms) { close(model) }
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
            let picked = model.picks.summaries(usesFont: prefersFont)
            if pad.climbs.isEmpty && picked.isEmpty {
                Text("Nothing yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            ForEach(Array(picked.enumerated()), id: \.offset) { BoulderSummaryRow(boulder: $0.element) }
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
