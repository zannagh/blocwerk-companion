import Foundation

/// The "Name" tool goes from hold to hold with the keyboard up.
extension HoldEditorSession {
    /// Under "Name" every hold shows its name, whatever the layer says; the layer's switch stays as it is.
    var showsNames: Bool {
        layers.names || tool == .name
    }
}
