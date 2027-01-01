import Foundation

/// What is wrong with the shape of a hold cut out of its wall, in plain words.
enum HoldCutText {
    /// A cut up to here only takes the rim at the wall. Above it a part of the hold is missing.
    static let usualHeight: Float = 0.005

    /// Nil for a hold that came out clean and for a loose one.
    static func warning(for result: HoldScanResult) -> String? {
        let missing = missingBack(of: result)
        if result.isFree == false {
            let rest = "Some wall or a neighbour may still be part of the shape."
            return missing.map { rest + " The back \($0) mm of the hold are missing." } ?? rest
        }
        if result.isSplit == true {
            return "The hold touches a neighbour, which was cut off along the crease between them. "
                + "Look whether the shape is whole there."
        }
        return missing.map {
            "The hold touches a neighbour or an uneven wall. To free it the cut had to go higher: "
                + "its back \($0) mm are missing."
        }
    }

    /// Whole millimetres, nil when the cut was as low as usual.
    static func missingBack(of result: HoldScanResult) -> Int? {
        result.cutHeight.flatMap { $0 > usualHeight ? Int(($0 * 1000).rounded()) : nil }
    }
}
