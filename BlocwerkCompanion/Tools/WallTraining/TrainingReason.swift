import Foundation

/// Why an administrator kept a version out, as its owner reads it.
enum TrainingReason {
    static func text(_ key: String?) -> String? {
        switch key {
        case "Blurred": "The photo is blurred. A sharper one of the same wall is welcome."
        case "OutlinesDoNotFit": "The outlines do not fit the holds."
        case "PersonVisible": "A person can still be seen in the photo."
        case "RightsUnclear": "It is not clear that this photo may be used."
        case "NoClimbingWall": "The photo does not show a climbing wall."
        default: nil
        }
    }
}
