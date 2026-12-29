import Foundation

/// The "Name" tool goes from hold to hold with the keyboard up.
extension HoldEditorSession {
    /// The bar's tools; "Mark" only where there are marks.
    var barTools: [HoldEditorTool] {
        HoldEditorTool.bar(active: tool).filter { model.offers.marks || $0 != .mark }
    }

    /// Without cutting and joining, "Shape" has relatives only while it has an outline to act on; "Mark" has one only
    /// where the instance takes pull directions.
    func hasRelatives(_ tool: HoldEditorTool) -> Bool {
        tool.hasRelatives && (tool != .shape || model.offers.joins || isShaping)
            && (tool != .mark || model.takesDirections)
    }

    /// Under "Name" every hold shows its name, whatever the layer says; the layer's switch stays as it is.
    var showsNames: Bool {
        layers.names || tool == .name
    }
}
