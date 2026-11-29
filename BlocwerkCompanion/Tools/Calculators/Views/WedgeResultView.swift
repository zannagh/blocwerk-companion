import SwiftUI

/// A wedge's folds and sizes, its side view and the cutting plan.
struct WedgeResultView: View {
    let result: WedgeResult
    let wallAngle: Double
    let thickness: Double

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            StatGrid(items: result.summary)
            if !DebugLaunch.hidesDiagram {
                BWCard(title: "Cross Section (side view)") {
                    CrossSectionView(result: result, wallAngle: wallAngle)
                    Text("Fold angles are the included angle between adjoining panels. For a panel seating flat against the wall, tilt your blade by the fold angle.")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            PieceList(pieces: result.pieces, bevelLabel: "angle", plan: plan)
        }
    }

    private var plan: CuttingPlanDocument {
        CuttingPlanDocument(title: "Angle Change Wedge", fileName: CuttingPlanContent.fileName("Angle Change Wedge")) {
            [result, wallAngle, thickness] in
            CuttingPlanContent.wedge(result, wallAngle: wallAngle, thickness: thickness)
        }
    }
}
