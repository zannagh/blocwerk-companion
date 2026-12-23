import SwiftUI

/// "Report this …": the reasons, an optional note, Send; then the promise to look at it as soon as possible and "Also
/// block".
struct ReportSheet: View {
    @State var model: ReportModel

    @Environment(InstanceStore.self) private var instances
    @Environment(ModerationStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                header
                if let message = model.message {
                    BWNotice(text: message, kind: .warning)
                }
                switch model.step {
                case .compose:
                    ReportComposeStep(model: model) { run { await model.send(with: service, store: store) } }
                case .sent, .blocked:
                    ReportSentStep(model: model) { run { await model.blockAuthor(with: service, store: store) } } done: {
                        dismiss()
                    }
                }
            }
            .padding(BWSpace.xxxl)
        }
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isWorking)
    }

    private var service: (any ModerationService)? {
        ModerationServices.current(instances: instances)
    }

    private var header: some View {
        HStack {
            Text(model.step == .compose ? "Report this \(model.target.kind.noun)" : "Thanks for reporting")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .foregroundStyle(.bwTextSecondary)
                .disabled(model.isWorking)
        }
    }

    private func run(_ work: @escaping @MainActor () async -> Void) {
        Task { await work() }
    }
}
