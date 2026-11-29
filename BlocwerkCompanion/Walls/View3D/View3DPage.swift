import SwiftUI

/// The wall's 3D view, as the web's `/walls/{w}/3d` (with `?boulder=` for a boulder's holds), shown in a locked-down
/// web view. The device key stays in the app: the page loads a short-lived signed viewer URL.
struct View3DPage: View {
    @Environment(\.wallDataSource) private var source
    @Environment(AuthStore.self) private var auth
    @State private var model: View3DModel

    init(wallId: UUID, boulderId: UUID?) {
        _model = State(initialValue: View3DModel(wallId: wallId, boulderId: boulderId))
    }

    var body: some View {
        VStack(spacing: 0) {
            BWBackTitle(title: model.boulderId == nil ? "Wall in 3D" : "Boulder in 3D")
                .padding(.horizontal, BWSpace.xxl)
                .padding(.vertical, BWSpace.xl)
            content
        }
        .background(.bwBg)
        .bwTopBar()
        .task {
            // Update mode from the wall document first (it also holds offline); the instance says it again.
            if let wall = try? await source?.wall(model.wallId).wall, WallUpdateMode.hides(wall, readerId: auth.readerId) {
                model.pageFailed(View3DStatus.underMaintenance.message)
                return
            }
            await model.load(from: service)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            BWLoadingText()
            Spacer()
        case .failed(let message):
            BWPage {
                BWEmptyState(title: "The 3D view is not available", message: message) {
                    Button("Try again") { Task { await model.load(from: service) } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            }
        case .ready(let session):
            View3DWebView(session: session, wallId: model.wallId) { model.pageFailed($0) }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var service: (any View3DService)? {
        source.map(View3DServices.service(for:))
    }
}
