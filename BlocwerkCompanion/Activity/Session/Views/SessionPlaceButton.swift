import SwiftUI

/// The way to where the session is: its wall or its gym. Nothing for a session in no place.
struct SessionPlaceButton: View {
    let session: ClimbingSession

    @Environment(\.openOnWalls) private var openOnWalls
    @Environment(\.openGym) private var openGym

    var body: some View {
        if let wallId = session.wallId, let openOnWalls {
            button("Go to wall") { openOnWalls(WallRequest(wallId: wallId)) }
        } else if let gymId = session.gymId, let openGym {
            button("Go to gym") { openGym(gymId) }
        }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }
}
