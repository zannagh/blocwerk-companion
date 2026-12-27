import SwiftUI

/// "When was this send?": the day and time, "Move" and "Cancel", and a refusal in one line under the buttons.
struct MoveClimbSheet: View {
    @State var model: MoveClimbModel
    let moved: (ClimbMove) -> Void
    let cancelled: () -> Void
    /// The climb is not there any more: the sheet says so and stays, the list is read again.
    let gone: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        BWPage {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text(model.target.question)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                // The label stands above: beside the pickers it has no room at the largest text sizes.
                Text("Day and time")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityHidden(true)
                DatePicker(
                    "Day and time", selection: $model.picked, in: MoveClimbModel.earliest...model.latest,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .environment(\.timeZone, model.zone)
                buttons
                if let error = model.error {
                    BWNotice(text: error, kind: .danger)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bwCard(padding: BWSpace.xxl)
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.fraction(0.4), .large])
        .presentationBackground(.bwBg)
        .interactiveDismissDisabled(model.isBusy)
    }

    private var buttons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { move; cancel }
            VStack(spacing: BWSpace.m) { move; cancel }
        }
    }

    private var move: some View {
        Button("Move") {
            Task {
                if let answer = await model.move() {
                    moved(answer)
                } else if model.isGone {
                    gone()
                }
            }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(model.isBusy)
    }

    private var cancel: some View {
        Button("Cancel") { cancelled() }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(model.isBusy)
    }
}
