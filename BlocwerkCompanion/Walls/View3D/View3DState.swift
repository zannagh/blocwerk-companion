import Foundation

/// Where the 3D screen is: asking for a viewer URL, showing it, or explaining why it can't.
enum View3DState: Equatable {
    case loading
    case ready(View3DSession)
    case failed(String)
}
