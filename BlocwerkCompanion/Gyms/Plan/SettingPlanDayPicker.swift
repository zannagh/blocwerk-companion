import SwiftUI

/// A labelled day of the gym's calendar. Days have no time zone, so the picker works in UTC.
struct SettingPlanDayPicker: View {
    let title: String
    let day: CalendarDay
    /// The earliest day to choose.
    let first: CalendarDay
    let pick: (CalendarDay) -> Void

    var body: some View {
        DatePicker(
            title, selection: Binding(get: { day.date }, set: { pick(.today(now: $0)) }),
            in: CalendarDay.calendar.startOfDay(for: first.date)..., displayedComponents: .date)
            .environment(\.timeZone, .gmt)
            .bwFont(.secondary)
            .foregroundStyle(.bwText)
            .frame(minHeight: 44)
    }
}
