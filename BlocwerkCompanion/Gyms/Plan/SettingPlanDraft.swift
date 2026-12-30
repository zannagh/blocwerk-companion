import Foundation

/// The date and finishing time as picked in a row and not saved yet.
struct SettingPlanDraft: Equatable, Sendable {
    var day: CalendarDay?
    var finishBy: ClockTime?

    init(_ section: SectionPlan) {
        day = section.day
        finishBy = section.ownFinishBy
    }

    func differs(from section: SectionPlan) -> Bool {
        day != section.day || finishBy != section.ownFinishBy
    }
}
