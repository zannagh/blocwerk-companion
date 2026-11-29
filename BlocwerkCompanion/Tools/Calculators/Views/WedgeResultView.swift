import SwiftUI

/// A wedge's folds and sizes, its side view and the cutting plan.
struct WedgeResultView: View {
    let result: WedgeResult
    let wallAngle: Double

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            StatGrid(items: stats)
            if !DebugLaunch.hidesDiagram {
                BWCard(title: "Cross Section (side view)") {
                    CrossSectionView(result: result, wallAngle: wallAngle)
                    Text("Fold angles are the included angle between adjoining panels. For a panel seating flat against the wall, tilt your blade by the fold angle.")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            PieceList(pieces: result.pieces, bevelLabel: "angle")
        }
    }

    private var stats: [(label: String, value: String)] {
        var items = [("Angle Change", degrees(result.angleChange))]
        if let faceToLower = result.faceToLowerFold, let lowerToWall = result.lowerToWallFold {
            items += [
                ("Face → Lower Fold", degrees(faceToLower)), ("Lower → Wall Fold", degrees(lowerToWall)),
                ("Lower Portion Length", millimetres(result.lowerPortionLength)),
            ]
        } else {
            items.append(("Base Length", millimetres(result.lowerPortionLength)))
        }
        items += [
            ("Tip from Wall", millimetres(result.depth)), ("Wall Footprint", millimetres(result.wallFootprint)),
            ("Overall Width", millimetres(result.overallWidth)),
        ]
        return items
    }

    private func degrees(_ value: Double) -> String {
        "\(GeometryMath.one(value))°"
    }

    private func millimetres(_ value: Double) -> String {
        "\(GeometryMath.one(value)) mm"
    }
}
