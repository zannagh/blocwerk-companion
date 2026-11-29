import SwiftUI

/// What a cutting-plan PDF says: its title, the key dimensions, the assembled drawing and each distinct piece with its
/// count and the wood thickness. Built from a calculator's result.
struct CuttingPlanContent {
    let title: String
    let fileName: String
    let thickness: Double
    let summary: [(label: String, value: String)]
    /// The assembled drawing for the front page (isometric view or cross section), already sized for its box.
    let assembly: AnyView
    let caption: String
    let pieces: [(piece: CutPiece, count: Int)]
    var bevelLabel = "bevel"

    /// A volume's plan.
    @MainActor
    static func volume(_ result: VolumeResult, title: String, thickness: Double) -> CuttingPlanContent {
        CuttingPlanContent(
            title: title, fileName: Self.fileName(title), thickness: thickness, summary: result.summary,
            assembly: AnyView(IsometricView(result: result)), caption: "Isometric",
            pieces: PieceList.groups(result.pieces))
    }

    /// A wedge's plan.
    @MainActor
    static func wedge(_ result: WedgeResult, wallAngle: Double, thickness: Double) -> CuttingPlanContent {
        CuttingPlanContent(
            title: "Angle Change Wedge", fileName: Self.fileName("Angle Change Wedge"), thickness: thickness,
            summary: result.summary, assembly: AnyView(CrossSectionView(result: result, wallAngle: wallAngle)),
            caption: "Cross section", pieces: PieceList.groups(result.pieces), bevelLabel: "angle")
    }

    /// `hip-roof-volume-cutting-plan.pdf`, as the web names it.
    static func fileName(_ title: String) -> String {
        title.lowercased().replacingOccurrences(of: " ", with: "-") + "-cutting-plan.pdf"
    }

    var pieceCount: Int {
        pieces.reduce(0) { $0 + $1.count }
    }
}

extension VolumeResult {
    /// The summary tiles and the PDF's key dimensions.
    var summary: [(label: String, value: String)] {
        [
            ("Dihedral Angle", "\(GeometryMath.one(dihedralAngle))°"),
            ("Miter Angle", "\(GeometryMath.one(miterAngle))°"),
            ("Base Bevel", "\(GeometryMath.one(baseBevelAngle))°"),
            ("Slant Height", "\(GeometryMath.one(slantHeight)) mm"),
        ]
    }
}

extension WedgeResult {
    var summary: [(label: String, value: String)] {
        var items = [("Angle Change", "\(GeometryMath.one(angleChange))°")]
        if let faceToLowerFold, let lowerToWallFold {
            items += [
                ("Face → Lower Fold", "\(GeometryMath.one(faceToLowerFold))°"),
                ("Lower → Wall Fold", "\(GeometryMath.one(lowerToWallFold))°"),
                ("Lower Portion Length", "\(GeometryMath.one(lowerPortionLength)) mm"),
            ]
        } else {
            items.append(("Base Length", "\(GeometryMath.one(lowerPortionLength)) mm"))
        }
        items += [
            ("Tip from Wall", "\(GeometryMath.one(depth)) mm"),
            ("Wall Footprint", "\(GeometryMath.one(wallFootprint)) mm"),
            ("Overall Width", "\(GeometryMath.one(overallWidth)) mm"),
        ]
        return items
    }
}
