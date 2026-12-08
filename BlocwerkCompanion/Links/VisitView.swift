import SwiftUI

/// A visitor link opened in the app: the web landing page's states and its Start visit; then the wall as the guest
/// sees it, read-only, until the visit ends. A member is sent to the wall instead.
struct VisitView: View {
    @State private var model: VisitModel
    let openWall: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss

    init(link: VisitLink, api: VisitAPI, openWall: @escaping (UUID) -> Void) {
        _model = State(initialValue: VisitModel(link: link, api: api))
        self.openWall = openWall
    }

    var body: some View {
        NavigationStack {
            content
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
        }
        .accessibilityAction(.escape) { dismiss() }
        .task { await model.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            BWPage { BWLoadingText() }
        case .failed(let message):
            BWPage {
                BWNotice(text: message, kind: .danger)
                Button("Try again") { Task { await model.load() } }.buttonStyle(BWSecondaryButtonStyle())
            }
        case .landing(let answer):
            landing(answer)
        case .visiting(let wallId, let until):
            VisitWebView(origin: model.link.origin, wallId: wallId, cookies: model.cookies)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(until.map { "Visiting until \(GalleryFormat.dateTime($0))" } ?? "Visiting")
        }
    }

    private func landing(_ answer: VisitLinkResponse) -> some View {
        BWPage {
            BWPageTitle(VisitTexts.title(answer))
            Text(VisitTexts.body(answer)).bwFont(.body).foregroundStyle(.bwText)
            if answer.state == .open {
                Text(VisitTexts.onceNote).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Button(model.isStarting ? "Starting..." : "Start visit") { Task { await model.start() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(model.isStarting)
            }
            if answer.state == .goToWall, let wallId = answer.wallId {
                Button("Open the wall") {
                    dismiss()
                    openWall(wallId)
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
        }
    }
}
