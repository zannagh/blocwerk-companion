import SwiftUI

/// "Show the scan view on kiosks", with the website's warning about who can be seen in it.
struct WallScanViewRow: View {
    let isOn: Bool
    let set: @MainActor (Bool) async -> WallScanViewSaid

    @State private var said: WallScanViewSaid?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Toggle("Show the scan view (zoom and 3D magnifier) on kiosks", isOn: Binding(get: { isOn }, set: save))
                .toggleStyle(.switch)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            Text("The scan view is the sharp close-up you get when you zoom into a panel photo, and the 3D magnifier "
                + "when you press and hold. Both are made from the scan's video, so they can show people who were at "
                + "the wall while it was scanned, more sharply than the panel photos do.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            Text(Self.state(isOn: isOn)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let said {
                BWNotice(text: said.words, kind: said.isSaved ? .success : .danger)
            }
        }
    }

    static func state(isOn: Bool) -> String {
        (isOn
            ? "It is on for this wall's tablet: anyone at the tablet can zoom into the scan imagery."
            : "It is off for this wall's tablet. Members still see it on their own devices.")
            + " Share links and read-only guests don't get the scan view. On a public wall, visitors who aren't "
            + "members can see it, whatever this switch says. The tablet loads the imagery only where somebody zooms "
            + "in and never keeps it on the device."
    }

    private func save(_ shown: Bool) {
        said = nil
        Task {
            let answer = await set(shown)
            said = answer
            AccessibilityNotification.Announcement(answer.words).post()
        }
    }
}
