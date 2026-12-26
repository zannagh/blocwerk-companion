import SwiftUI

extension EnvironmentValues {
    /// Brings the pill that asks a visitor for an account; nil on a page without the pill.
    @Entry var askVisitor: ((VisitorAction) -> Void)?
}
