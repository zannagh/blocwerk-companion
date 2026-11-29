import SwiftUI

/// A volume's saw angles, the assembled view and the cutting plan.
struct VolumeResultView: View {
    let result: VolumeResult
    let title: String
    let thickness: Double

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            StatGrid(items: result.summary)
            if !DebugLaunch.hidesDiagram {
                BWCard(title: "Assembled View") {
                    IsometricView(result: result)
                }
            }
            PieceList(pieces: result.pieces, plan: plan)
        }
    }

    private var plan: CuttingPlanDocument {
        CuttingPlanDocument(title: title, fileName: CuttingPlanContent.fileName(title)) { [result, title, thickness] in
            CuttingPlanContent.volume(result, title: title, thickness: thickness)
        }
    }
}
