import SwiftUI

/// Said when part of the filter the reader left on the map is no longer in the gym: it was left out.
struct GymMapKeptNote: View {
    let words: String
    let clear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            BWNotice(text: "Your kept filter (\(words)) no longer fits this gym: what is gone from it is left out.", kind: .info)
            Button("Clear filter", action: clear)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("gym-filter-gone")
    }
}
