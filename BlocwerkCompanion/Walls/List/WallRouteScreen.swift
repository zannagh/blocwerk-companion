import SwiftUI

/// The page of a route on the Walls tab.
struct WallRouteScreen: View {
    let route: WallRoute

    var body: some View {
        switch route {
        case .wall(let wallId):
            WallView(wallId: wallId)
        case .boulder(let wallId, let boulderId):
            BoulderView(wallId: wallId, boulderId: boulderId)
        case .member(let userId):
            MemberProfileView(userId: userId)
        case .newBoulder(let wallId, let origin):
            BoulderEditorView(wallId: wallId, mode: .create(variantOf: origin))
        case .editBoulder(let wallId, let boulderId):
            BoulderEditorView(wallId: wallId, mode: .revise(boulderId))
        }
    }
}
