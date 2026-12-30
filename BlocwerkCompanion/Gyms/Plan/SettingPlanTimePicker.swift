import SwiftUI

/// A labelled time on the gym's clock.
struct SettingPlanTimePicker: View {
    let title: String
    let time: ClockTime
    let pick: (ClockTime) -> Void

    var body: some View {
        DatePicker(
            title, selection: Binding(get: { time.date }, set: { pick(ClockTime(of: $0)) }),
            displayedComponents: .hourAndMinute)
            .environment(\.timeZone, .gmt)
            .bwFont(.secondary)
            .foregroundStyle(.bwText)
            .frame(minHeight: 44)
    }
}
