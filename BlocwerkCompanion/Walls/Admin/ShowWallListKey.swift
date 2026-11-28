import SwiftUI

extension EnvironmentValues {
    /// Goes back to My Walls and reads it again (after deleting or leaving a wall).
    @Entry var showWallList: () -> Void = {}
}
