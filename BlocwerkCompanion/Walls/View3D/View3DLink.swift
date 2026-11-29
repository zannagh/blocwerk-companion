import SwiftUI

/// "View in 3D", shown only when the instance says the wall has a 3D model (the web's `Wall3DLink`). It opens the 3D
/// view of the wall, or with a boulder, of its holds.
struct View3DLink: View {
    let wallId: UUID
    var boulderId: UUID?

    @Environment(\.wallDataSource) private var source
    @State private var status: View3DStatus?

    var body: some View {
        Group {
            if status == .ok {
                NavigationLink(value: WallRoute.view3D(wallId: wallId, boulderId: boulderId)) {
                    Label("View in 3D", systemImage: "cube")
                }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            } else {
                // Something to attach the task to: an empty group never appears, so it would never ask.
                Color.clear.frame(height: 0)
            }
        }
        .task(id: source?.cacheIdentity) {
            guard let source else {
                return
            }
            status = await View3DServices.status(of: wallId, in: source)
        }
    }
}
