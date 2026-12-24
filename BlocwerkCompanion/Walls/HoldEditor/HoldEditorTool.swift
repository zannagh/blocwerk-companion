/// The editor's tools. The bar shows five; "Remove" is a relative of "Add" and takes its place while it is picked.
enum HoldEditorTool: CaseIterable, Sendable {
    case select, add, remove, shape, colour, mark

    static func bar(active: HoldEditorTool) -> [HoldEditorTool] {
        [.select, active == .remove ? .remove : .add, .shape, .colour, .mark]
    }

    var title: String {
        switch self {
        case .select: "Select"
        case .add: "Add"
        case .remove: "Remove"
        case .shape: "Shape"
        case .colour: "Colour"
        case .mark: "Mark"
        }
    }

    var symbol: String {
        switch self {
        case .select: "cursorarrow"
        case .add: "plus.circle"
        case .remove: "minus.circle"
        case .shape: "scissors"
        case .colour: "paintbrush"
        case .mark: "exclamationmark.arrow.circlepath"
        }
    }

    /// Whether a sheet of relatives opens when the active tool is tapped again.
    var hasRelatives: Bool {
        self == .add || self == .remove || self == .shape
    }

    /// Whether a picked hold stays picked under this tool.
    var keepsSelection: Bool {
        self == .select || self == .shape
    }
}
