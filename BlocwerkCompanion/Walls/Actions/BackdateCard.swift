import SwiftUI

/// "Log at a specific time", as the web's backdate card: a date and time no later than now, then Attempt, Send or
/// Flash at that moment.
struct BackdateCard: View {
    let log: (AscentType, Date) -> Void

    @State private var isOpen = false
    @State private var when = Date.now

    var body: some View {
        DisclosureGroup("Log at a specific time", isExpanded: $isOpen) {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                DatePicker("When did you climb it?", selection: $when, in: ...Date.now)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                AttemptBar { log($0, when) }
            }
            .padding(.top, BWSpace.xl)
        }
        .bwFont(.button)
        .foregroundStyle(.bwTextHeading)
        .tint(.bwTextSecondary)
        .bwCard(padding: BWSpace.xxl)
        .onChange(of: isOpen) {
            if isOpen {
                when = .now
            }
        }
    }
}
