import SwiftUI

/// A quiet line on how the wall's direction was chosen.
struct ReferenceLine: View {
    let coverage: CoverageDisplay

    private var text: String {
        guard coverage.reference != nil else {
            return "Wall direction: looking for the wall…"
        }
        return coverage.referenceIsManual
            ? "Wall direction: the surface you tapped"
            : "Wall direction: the marked surface, found automatically · tap another to change"
    }

    var body: some View {
        Label(text, systemImage: "scope")
            .bwFont(.caption)
            .foregroundStyle(.bwTextSecondary)
    }
}
