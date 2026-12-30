import SwiftUI

/// "Barred from this gym", for the gym's admins, in the website's words.
struct GymBarredCard: View {
    let model: GymBarsModel

    @State private var takingDown: GymBar?
    @State private var lifting: GymBar?

    static let takeDownQuestion = "Delete all their comments, videos, ratings and grade votes in this gym's sections, and "
        + "take down the boulders they added? Deleted things can't be brought back. Their own logs stay."
    static let liftQuestion = "Let them take part again? What was taken down stays away."

    var body: some View {
        BWCard(title: "Barred from this gym") {
            Text("They can read the sections, but not log, rate, vote or write there. You see the names of people who show "
                + "theirs in gyms.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            notices
            ForEach(model.bars) { row($0) }
        }
        .confirmationDialog(
            Self.takeDownQuestion, isPresented: asks($takingDown), titleVisibility: .visible, presenting: takingDown
        ) { bar in
            Button("Take it down", role: .destructive) { Task { await model.takeDown(bar) } }
        }
    }

    @ViewBuilder
    private var notices: some View {
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let error = model.readError {
            BWNotice(text: error, kind: .danger)
        }
        if let said = model.said {
            BWNotice(text: said, kind: .success)
        }
    }

    /// One below the other, so that the largest text still fits.
    private func row(_ bar: GymBar) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(bar.who).bwFont(.body).foregroundStyle(.bwText)
            Text(bar.sinceWords).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Group {
                Button("Take down what they added") { takingDown = bar }
                Button("Lift the bar") { lifting = bar }
                    .confirmationDialog(
                        Self.liftQuestion, isPresented: asksLift(bar), titleVisibility: .visible
                    ) {
                        Button("Lift the bar") { Task { await model.lift(bar) } }
                    }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(model.isBusy)
            .accessibilityHint("\(bar.who), \(bar.sinceWords)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, BWSpace.s)
    }

    private func asks(_ bar: Binding<GymBar?>) -> Binding<Bool> {
        Binding(get: { bar.wrappedValue != nil }, set: { if !$0 { bar.wrappedValue = nil } })
    }

    private func asksLift(_ bar: GymBar) -> Binding<Bool> {
        Binding(get: { lifting?.id == bar.id }, set: { if !$0 { lifting = nil } })
    }
}
