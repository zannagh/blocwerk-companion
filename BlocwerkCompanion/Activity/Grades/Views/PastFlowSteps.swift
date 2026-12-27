import SwiftUI

/// The screen of the step the flow is on, with the buttons that lead on, back, or out.
struct PastFlowSteps: View {
    let flow: PastFlowModel
    /// Where the gyms are read for step 3; nil where there are none.
    let gyms: (any GymService)?
    let cancel: () -> Void

    @FocusState private var isTyping: Bool

    var body: some View {
        switch flow.step {
        case .times:
            times
        case .place:
            place
        case .gym:
            PastGymStep(flow: flow, gyms: gyms)
            back
        case .wall:
            PastWallStep(flow: flow)
            back
        case .classic:
            if let error = flow.error {
                BWNotice(text: error, kind: .danger)
            }
            PastSessionForm(model: flow.model)
            cancelButton
        }
    }

    @ViewBuilder
    private var times: some View {
        PastTimesCard(model: flow.model, isTyping: $isTyping)
        Text(Self.summary(of: flow.model, long: false))
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
        notice
        Button(flow.isBusy ? "Opening..." : "Next") {
            isTyping = false
            Task { await flow.next() }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(flow.isBusy)
        cancelButton
    }

    @ViewBuilder
    private var place: some View {
        Text(Self.summary(of: flow.model, long: true))
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
        Text("Where did you climb?")
            .bwFont(.sectionTitle)
            .foregroundStyle(.bwTextHeading)
            .accessibilityAddTraits(.isHeader)
        VStack(spacing: BWSpace.m) {
            choice(.gym, symbol: "building.2", name: "Gym", detail: "Tick the boulders that hung that day.")
            choice(.home, symbol: "house", name: "Home", detail: "A home wall: tick its boulders.")
            choice(.gradesOnly, symbol: "number", name: "Grades only", detail: "Just count grades, no boulders.")
        }
        .disabled(flow.isBusy || flow.model.isAdding)
        notice
        if flow.startsAtPlace {
            cancelButton
        } else {
            back
        }
    }

    private func choice(_ choice: PastChoice, symbol: String, name: String, detail: String) -> some View {
        Button {
            Task { await flow.choose(choice) }
        } label: {
            PlaceRow(symbol: symbol, name: name, detail: detail)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var notice: some View {
        if let error = flow.error {
            BWNotice(text: error, kind: .danger)
        }
    }

    private var back: some View {
        Button("Back") { flow.back() }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(flow.isBusy)
    }

    private var cancelButton: some View {
        Button("Cancel", action: cancel)
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(flow.isBusy || flow.model.isAdding)
    }

    /// "14:21 – 15:51 on Thu 24 Dec." or, for the next step, "Thu 24 Dec, 14:21 – 15:51"; the year only when it is not this one.
    private static func summary(of model: PastSessionModel, long: Bool) -> String {
        let minutes = model.minutes ?? 0
        let end = model.start.addingTimeInterval(Double(minutes) * 60)
        let clock = ActivityFormat.formatted(model.start, "HH:mm") + " – " + ActivityFormat.formatted(end, "HH:mm")
        let isThisYear = Calendar.current.isDate(model.start, equalTo: .now, toGranularity: .year)
        let day = ActivityFormat.formatted(model.start, isThisYear ? "EEE d MMM" : "EEE d MMM yyyy")
        return long ? "\(day), \(clock)" : "\(clock) on \(day)."
    }
}
