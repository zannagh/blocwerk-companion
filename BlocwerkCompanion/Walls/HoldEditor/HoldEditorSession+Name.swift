import Foundation

/// The "Name" tool goes from hold to hold with the keyboard up.
extension HoldEditorSession {
    /// The bar's tools; "Mark" only where there are marks, and in its place "Pull" where there are only arrows.
    var barTools: [HoldEditorTool] {
        HoldEditorTool.bar(active: tool).compactMap { tool in
            guard tool == .mark, !model.offers.marks else {
                return tool
            }
            return model.takesDirections ? .pull : nil
        }
    }

    /// Without cutting and joining, "Shape" has relatives only while it has an outline to act on; "Mark" and "Pull" are
    /// each other's only where there are both.
    func hasRelatives(_ tool: HoldEditorTool) -> Bool {
        tool.hasRelatives && (tool != .shape || model.offers.joins || isShaping)
            && ((tool != .mark && tool != .pull) || (model.offers.marks && model.takesDirections))
    }

    /// Under "Name" every hold shows its name, whatever the layer says; the layer's switch stays as it is.
    var showsNames: Bool {
        layers.names || tool == .name
    }
}
