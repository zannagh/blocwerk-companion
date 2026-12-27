import SwiftUI

/// "Change day or length": the times card of "Log a past session" with the session's own values, "Move" and "Cancel",
/// and a refusal in one line under the buttons.
struct ChangeSessionTimeSheet: View {
    @State var model: ChangeSessionTimeModel
    let moved: (SessionTimeMove) -> Void
    /// The change was answered with something unreadable: it probably went through.
    let unreadable: () -> Void
    let cancelled: () -> Void

    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        BWPage {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("Change day or length")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                PastTimesCard(model: model.times, isTyping: $isTyping)
                buttons
                if let error = model.error {
                    BWNotice(text: error, kind: .danger)
                }
            }
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.bwBg)
        .interactiveDismissDisabled(model.isBusy)
    }

    private var buttons: some View {
        // Stacked at the largest text sizes: side by side "Cancel" would break into letters.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: BWSpace.m)) : AnyLayout(HStackLayout(spacing: BWSpace.m))
        return layout { move; cancel }
    }

    private var move: some View {
        Button("Move") {
            isTyping = false
            Task {
                if let answer = await model.move() {
                    moved(answer)
                } else if model.answerUnreadable {
                    unreadable()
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
