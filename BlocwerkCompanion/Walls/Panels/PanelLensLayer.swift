import SwiftUI

/// The magnifier over everything on the screen (a card's border, the buttons on the photo, the bars): the photo's, or
/// the one that turns 3D where the wall's scan mesh is there for this photo.
struct PanelLensLayer: View {
    let wallId: UUID
    let image: UIImage
    let point: PanelLensPoint
    /// The photo's size on screen.
    let shown: CGSize
    let holds: [HoldsDocumentHold]
    let roles: [UUID: HoldRole]?
    let scan: ScanViewPanel?
    let mesh: ScanViewMesh?

    @Environment(AppSettings.self) private var settings

    var body: some View {
        TopOfWindow {
            if let scan, scan.camera != nil, let mesh {
                ScanLensOverlay(
                    wallId: wallId, image: image, point: point, shown: shown, holds: holds, roles: roles,
                    dial: settings.lensMagnification, panel: scan, mesh: mesh)
            } else {
                PanelLens(
                    image: image, point: point, shown: shown, holds: holds, roles: roles, dial: settings.lensMagnification)
            }
        }
        .allowsHitTesting(false)
    }
}
