import SwiftUI

/// A volume's saw angles, the assembled view and the cutting plan.
struct VolumeResultView: View {
    let result: VolumeResult

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            StatGrid(items: [
                ("Dihedral Angle", "\(GeometryMath.one(result.dihedralAngle))°"),
                ("Miter Angle", "\(GeometryMath.one(result.miterAngle))°"),
                ("Base Bevel", "\(GeometryMath.one(result.baseBevelAngle))°"),
                ("Slant Height", "\(GeometryMath.one(result.slantHeight)) mm"),
            ])
            if !DebugLaunch.hidesDiagram {
                BWCard(title: "Assembled View") {
                    IsometricView(result: result)
                }
            }
            PieceList(pieces: result.pieces)
        }
    }
}
