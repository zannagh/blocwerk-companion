import SwiftUI

/// A gym for somebody who is signed out, in a sheet with a stack of its own, as `PublicWallBrowser`.
struct PublicGymBrowser: View {
    let visit: PublicGymVisit
    let api: VisitorGymAPI
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSignIn) private var openSignIn
    @State private var path: [WallRoute]
    @State private var live = WallLiveCenter()

    init(visit: PublicGymVisit, api: VisitorGymAPI) {
        self.visit = visit
        self.api = api
        _path = State(initialValue: visit.pages)
    }

    var body: some View {
        NavigationStack(path: $path) {
            VisitorGymPage(gymId: visit.gymId, api: api)
                .navigationDestination(for: WallRoute.self) { route in
                    if Self.allows(route, in: visit.gymId) {
                        page(route)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        .environment(live)
        .environment(\.pushWallRoute) { path.append($0) }
        .environment(\.goToWalls) { dismiss() }
        .environment(\.openSignIn, signIn)
    }

    /// The sign-in is behind the sheet, which therefore closes first.
    private var signIn: (() -> Void)? {
        openSignIn.map { open in
            {
                dismiss()
                open()
            }
        }
    }

    @ViewBuilder
    private func page(_ route: WallRoute) -> some View {
        let service = VisitorGymService(api: api)
        switch route {
        case .gymSection(let gymId, let sectionId, _):
            VisitorSectionPage(gymId: gymId, sectionId: sectionId, service: service)
        case .sectionBoulder(let gymId, let sectionId, let boulderId):
            VisitorBoulderPage(gymId: gymId, boulderId: boulderId, isLinked: sectionId == nil, service: service)
        default:
            EmptyView()
        }
    }

    /// This gym's sections and boulders, nothing that needs an account.
    nonisolated static func allows(_ route: WallRoute, in gymId: UUID) -> Bool {
        switch route {
        case .gymSection(let id, _, let isArchive):
            id == gymId && !isArchive
        case .sectionBoulder(let id, _, _):
            id == gymId
        default:
            false
        }
    }
}
