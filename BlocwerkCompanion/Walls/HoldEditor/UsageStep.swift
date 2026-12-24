import UIKit

/// One step of the highlight "Usage": the holds with at least `from` boulders, up to the next step.
struct UsageStep {
    let key: String
    let from: Int
    let name: String
    let word: String
    let color: UIColor
}
