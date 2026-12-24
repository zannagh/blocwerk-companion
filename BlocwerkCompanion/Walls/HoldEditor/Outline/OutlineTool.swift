/// What a finger does to the picked hold's outline.
enum OutlineTool: CaseIterable {
    case points
    case brush
    case eraser

    var title: String {
        switch self {
        case .points: "Points"
        case .brush: "Brush"
        case .eraser: "Eraser"
        }
    }
}
