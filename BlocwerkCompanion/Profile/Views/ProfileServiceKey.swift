import SwiftUI

extension EnvironmentValues {
    /// The Profile screens' service; nil before an instance is set.
    @Entry var profileService: (any ProfileService)?
}
