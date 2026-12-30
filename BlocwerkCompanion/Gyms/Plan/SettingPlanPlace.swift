import Foundation

/// Where on the plan's page a change was asked for, so its refusal is said there.
enum SettingPlanPlace: Hashable, Sendable {
    /// The gym's own settings, at the top.
    case gym
    case section(UUID)
    /// The box for several ticked sections.
    case several
}
