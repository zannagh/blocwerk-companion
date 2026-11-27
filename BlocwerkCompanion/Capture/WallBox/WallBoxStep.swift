/// Where marking the wall box stands.
enum WallBoxStep: Equatable, Sendable {
    case floorStart
    case floorEnd
    case top
    case done

    var prompt: String {
        switch self {
        case .floorStart: "Tap where the wall meets the floor at its left end."
        case .floorEnd: "Now tap where the wall meets the floor at its right end."
        case .top: "Tap the top edge of the wall."
        case .done: "Adjust the box if needed, then start recording."
        }
    }
}
