import SwiftUI

extension EnvironmentValues {
    /// Opens a wall on the Walls tab, from anywhere inside it (after joining one).
    @Entry var openWall: (UUID) -> Void = { _ in }
}
