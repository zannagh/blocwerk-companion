import SwiftUI

/// "circuit" on a list row whose boulder, or a variant under it, is climbed in laps, as the web's `CircuitBadge`.
/// A variant is named, so the row's grade range does not read as one circuit's.
struct CircuitBadge: View {
    let family: BoulderFamily

    var body: some View {
        if let tag = family.circuit {
            Text(tag)
                .bwFont(.chip)
                .foregroundStyle(.bwTextSecondary)
                .lineLimit(1)
                .padding(.vertical, BWSpace.xxs)
                .padding(.horizontal, BWSpace.s)
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(.bwBorder) }
                .accessibilityHint(hint(tag))
        }
    }

    /// The tag is cut or only counts the variants, so their names are here in full.
    private func hint(_ tag: String) -> String {
        let about = "Climbed in laps, with a grade for each number of laps"
        return tag == "circuit" ? about : "\(about): \(family.circuitVariants.joined(separator: ", "))"
    }
}
