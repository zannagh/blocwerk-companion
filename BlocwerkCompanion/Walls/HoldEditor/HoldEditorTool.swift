/// The editor's tools. The bar shows five; "Name" is a relative of "Select", "Remove" of "Add", "Copy look" of "Colour",
/// "Pull" of "Mark", and each takes the other's place while it is picked.
enum HoldEditorTool: CaseIterable, Sendable {
    case select, name, add, remove, shape, colour, copy, mark, pull

    static func bar(active: HoldEditorTool) -> [HoldEditorTool] {
        let pick: HoldEditorTool = active == .name ? .name : .select
        return [pick, active == .remove ? .remove : .add, .shape, active == .copy ? .copy : .colour, active == .pull ? .pull : .mark]
    }

    var title: String {
        switch self {
        case .select: "Select"
        case .name: "Name"
        case .add: "Add"
        case .remove: "Remove"
        case .shape: "Shape"
        case .colour: "Colour"
        case .copy: "Copy look"
        case .mark: "Mark"
        case .pull: "Pull"
        }
    }

    var symbol: String {
        switch self {
        case .select: "cursorarrow"
        case .name: "character.cursor.ibeam"
        case .add: "plus.circle"
        case .remove: "minus.circle"
        case .shape: "hexagon"
        case .colour: "paintbrush"
        case .copy: "eyedropper"
        case .mark: "exclamationmark.arrow.circlepath"
        case .pull: "arrow.down.to.line"
        }
    }

    /// Whether a sheet of relatives opens when the active tool is tapped again.
    var hasRelatives: Bool {
        self == .shape || !relatives.isEmpty
    }

    /// The tools that share a place in the bar with this one, itself included; Shape's are not tools of the bar.
    var relatives: [HoldEditorTool] {
        switch self {
        case .select, .name: [.select, .name]
        case .add, .remove: [.add, .remove]
        case .colour, .copy: [.colour, .copy]
        case .mark, .pull: [.mark, .pull]
        case .shape: []
        }
    }

    /// Whether a picked hold stays picked under this tool.
    var keepsSelection: Bool {
        self == .select || self == .name || self == .shape || self == .pull
    }
}
