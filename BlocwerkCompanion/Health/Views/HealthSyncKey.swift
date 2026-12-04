import SwiftUI

extension EnvironmentValues {
    /// One `HealthSync` for the app, so its runs never overlap its page actions.
    @Entry var healthSync = HealthSync.shared
    @Entry var healthSaver = HealthSaver.shared
}

extension Notification.Name {
    /// Posted when Health changed activities' times, so screens showing them reload.
    static let healthTimesChanged = Notification.Name("healthTimesChanged")
    /// Posted when an activity's length or effort was changed here, so a workout written for it follows.
    static let activityEdited = Notification.Name("activityEdited")
}
