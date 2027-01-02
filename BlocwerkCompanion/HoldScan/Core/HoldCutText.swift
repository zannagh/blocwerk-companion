import Foundation

/// What is wrong with the shape of a hold cut out of its wall, in plain words.
enum HoldCutText {
    /// A cut up to here only takes the rim at the wall. Above it a part of the hold is missing.
    static let usualHeight: Float = 0.005

    /// Nil for a hold that came out clean and for a loose one.
    static func warning(for result: HoldScanResult) -> String? {
        let missing = missingBack(of: result)
        let isClosed = result.closed == true
        // A closed model has a back in their place, which is a guess.
        let clipped = missing.map { isClosed ? " " + guessed($0) : " The back \($0) mm of the hold are missing." }
        if result.keepsPart == true {
            return "The part cut off along a crease is put back. It ran out of the box, so some wall or a neighbour "
                + "may be part of the shape." + (clipped ?? "")
        }
        if result.isFree == false {
            return "Some wall or a neighbour may still be part of the shape." + (clipped ?? "")
        }
        if result.isSplit == true {
            let choice = result.other == nil ? "" : " If it did, that part can be put back."
            return "Something ran out of the box, so the shape was cut along a crease there. "
                + "Look whether that took a part of the hold." + choice + (clipped ?? "")
        }
        return missing.map {
            "The hold touches a neighbour or an uneven wall. To free it the cut had to go higher: "
                + (isClosed ? guessed($0) : "its back \($0) mm are missing.")
        }
    }

    private static func guessed(_ millimetres: Int) -> String {
        "The back \(millimetres) mm of the hold were not measured: a flat back stands in for them."
    }

    /// Whole millimetres, nil when the cut was as low as usual.
    static func missingBack(of result: HoldScanResult) -> Int? {
        result.cutHeight.flatMap { $0 > usualHeight ? Int(($0 * 1000).rounded()) : nil }
    }
}
