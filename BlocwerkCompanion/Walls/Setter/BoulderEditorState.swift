import Foundation

/// The setter form's state: loading the wall, ready, or why not.
enum BoulderEditorState: Equatable {
    case loading
    case ready
    case failed(String)
}
