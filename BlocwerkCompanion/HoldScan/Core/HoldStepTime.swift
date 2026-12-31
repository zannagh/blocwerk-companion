import Foundation

/// How long one step of a scan took.
struct HoldStepTime: Codable, Equatable, Sendable {
    enum Step: String, Codable, CaseIterable, Sendable {
        case mark
        case capture
        case place
        case model
        case cut

        var title: String {
            switch self {
            case .mark: "Mark the hold"
            case .capture: "Take the pictures"
            case .place: "Place the pictures"
            case .model: "Compute the model"
            case .cut: "Cut out the hold"
            }
        }
    }

    var step: Step
    var seconds: Double
}

extension [HoldStepTime] {
    var total: Double {
        reduce(0) { $0 + $1.seconds }
    }

    /// A step done again replaces its old time.
    mutating func set(_ step: HoldStepTime.Step, seconds: Double) {
        removeAll { $0.step == step }
        append(HoldStepTime(step: step, seconds: seconds))
        sort { Self.order($0.step) < Self.order($1.step) }
    }

    private static func order(_ step: HoldStepTime.Step) -> Int {
        HoldStepTime.Step.allCases.firstIndex(of: step) ?? 0
    }
}
