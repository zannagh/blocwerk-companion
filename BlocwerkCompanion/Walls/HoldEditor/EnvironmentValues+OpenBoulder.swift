import SwiftUI

extension EnvironmentValues {
    /// Shows a boulder of the wall above the page; nil where nothing can.
    @Entry var openBoulder: ((UUID) -> Void)?
}
