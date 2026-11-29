import SwiftUI

/// The TopLogger tab: the logbook import and the grade calibration stay on the web.
struct ProfileTopLoggerSection: View {
    var body: some View {
        BWCard(title: "TopLogger import") {
            Text("Import your TopLogger logbook and calibrate its grades on the web. Imported ascents count towards your boulder score.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            WebLinkRow(title: "TopLogger import", hint: "Logbook and grade calibration", path: "/profile?tab=topLogger")
        }
    }
}
