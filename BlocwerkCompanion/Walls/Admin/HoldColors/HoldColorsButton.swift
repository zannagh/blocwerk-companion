import SwiftUI

/// The button that asks for a colour for every hold without one, and what came of it.
struct HoldColorsButton: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.wallDataSource) private var source
    @State private var model: HoldColorsModel

    init(wallId: UUID) {
        _model = State(initialValue: HoldColorsModel(wallId: wallId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Button("Find colours for uncoloured holds", action: find)
                .buttonStyle(.bwSecondary)
                .disabled(model.isBusy)
            if model.isBusy {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("Finding hold colours")
            }
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let done = model.done {
                BWNotice(text: done, kind: .success)
            }
        }
        .onChange(of: model.failure ?? model.done) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    private func find() {
        Task {
            if await model.find(with: service) {
                _ = try? await source?.wall(model.wallId)
            }
        }
    }
}
