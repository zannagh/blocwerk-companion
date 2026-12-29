import SwiftUI

/// Reads the wall's border for the photo that is open, and again once the editor shows again: it may have been drawn
/// meanwhile. An instance that does not answer leaves the editor without it.
struct HoldEditorBorder: ViewModifier {
    let wallId: UUID
    let session: HoldEditorSession?
    let data: WallData?

    @Environment(InstanceStore.self) private var instances

    func body(content: Content) -> some View {
        content.task(id: session.map { ObjectIdentifier($0) }) {
            guard let session, let border = try? await source?.read(), !Task.isCancelled else {
                return
            }
            session.know(border)
        }
    }

    private var source: WallBorderSource? {
        if DebugLaunch.usesWallFixtures {
            return data.map(WallBorderSource.fixture)
        }
        return instances.client.map { WallBorderSource.instance($0, wallId: wallId) }
    }
}
