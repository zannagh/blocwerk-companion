import SwiftUI

/// The web's "Now" and "Then" pills on a boulder that needs a look: today's wall, or the wall the boulder was set on.
/// Both are shown with the active one marked, so neither reads as a status label.
struct GenerationToggle: View {
    @Binding var showsThen: Bool

    var body: some View {
        Picker("Wall generation", selection: $showsThen) {
            Text("Now").tag(false)
            Text("Then").tag(true)
        }
        .pickerStyle(.segmented)
        .accessibilityHint(showsThen ? "Showing the wall as it was when this boulder was set" : "Showing the wall as it is today")
    }
}
