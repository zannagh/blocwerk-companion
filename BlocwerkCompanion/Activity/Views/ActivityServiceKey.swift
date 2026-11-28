import SwiftUI

extension EnvironmentValues {
    /// The Activity screens' service; nil before an instance is set.
    @Entry var activityService: (any ActivityService)?
}
