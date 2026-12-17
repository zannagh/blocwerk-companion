import SwiftUI

/// "Process this scan", as the web's panel: the scan's photos with their panels, why it cannot start now, and the start.
/// The server checks everything again; this only shows it.
struct ScanProcessSheet: View {
    let started: () -> Void

    @Environment(\.wallAdmin) private var service
    @Environment(\.dismiss) private var dismiss
    @State private var model: ScanProcessModel

    init(wallId: UUID, scanId: UUID, started: @escaping () -> Void) {
        self.started = started
        _model = State(initialValue: ScanProcessModel(wallId: wallId, scanId: scanId))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                BWPageTitle("Process this scan")
                content
                buttons
            }
            .padding(BWSpace.xxl)
        }
        .presentationDetents([.medium, .large])
        .task { await model.load(service) }
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading {
            BWLoadingText()
        } else if model.isOlderServer {
            BWNotice(text: ScanProcessModel.olderServerMessage, kind: .info)
        } else if let info = model.info {
            if info.photos.isEmpty {
                BWNotice(text: "This scan has no panel photos; it cannot become an update.", kind: .warning)
            }
            ForEach($model.photos) { $choice in
                ScanProcessPhotoRow(choice: $choice)
            }
            .disabled(model.isBusy)
            Text("(0, 0) is the wall's centre panel; columns count to the right, rows downwards.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if let blocked = info.blocked {
                BWNotice(text: blocked, kind: .warning)
            }
            if let runner = info.runner, let text = runner.text {
                BWNotice(text: text, kind: runner.noticeKind)
            }
        }
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
    }

    private var buttons: some View {
        HStack(spacing: BWSpace.l) {
            Button("Start processing") {
                Task {
                    if await model.start(service) {
                        started()
                    }
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(!model.canStart)
            Button("Cancel") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.isBusy)
        }
    }
}
