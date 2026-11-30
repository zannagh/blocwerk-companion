/// The four parts of a good scan, in order. The stage advances by itself when its goal is met
/// (`StageTracker`); the climber can also skip ahead.
enum ScanStage: Int, CaseIterable, Comparable, Sendable {
    /// Walk along the wall at 2.5–3 m: finds the wall's outline. Never turns anything green.
    case farPass
    /// Horizontal strips at 0.8–1.2 m facing the wall, then a second set from about 30° to the
    /// side: this is what turns the wall green.
    case closeStrips
    /// The surfaces the strips miss, named one at a time: recess walls, overhang undersides,
    /// side walls.
    case specialAreas
    /// Back to 2.5–3 m, along the wall once more, ending where the scan started.
    case closingPass

    static func < (lhs: ScanStage, rhs: ScanStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var number: Int {
        rawValue + 1
    }

    var next: ScanStage? {
        ScanStage(rawValue: rawValue + 1)
    }

    var title: String {
        switch self {
        case .farPass: "Far pass"
        case .closeStrips: "Close strips"
        case .specialAreas: "Special areas"
        case .closingPass: "Closing far pass"
        }
    }

    /// One line under the title: what to do in this stage.
    func instruction(fromTheSide: Bool) -> String {
        switch self {
        case .farPass: "Walk slowly along the wall at 2.5–3 m."
        case .closeStrips where fromTheSide:
            "Same strips again, phone turned about 30° from the side."
        case .closeStrips: "Horizontal strips at 0.8–1.2 m, half a frame overlap, phone facing the wall."
        case .specialAreas: "Film what the hint names, one area at a time."
        case .closingPass: "Back to 2.5–3 m: walk the wall once more and end where you started."
        }
    }
}
