import SwiftUI

extension EnvironmentValues {
    /// Replaces the Walls tab's stack with these pages and reads My Walls again (after creating a wall).
    @Entry var showWallRoutes: ([WallRoute]) -> Void = { _ in }
}
