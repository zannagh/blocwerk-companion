import SwiftUI

/// Pushes a page on the Walls tab's stack from where a link cannot stand, as from a menu.
extension EnvironmentValues {
    @Entry var pushWallRoute: (WallRoute) -> Void = { _ in }
}
