import SwiftUI

/// The web's note on "Then" when some of the boulder's holds have no hold of that generation: the overlay is
/// incomplete, so a start or top that is not drawn is not read as "not part of the boulder".
struct BoulderThenNotice: View {
    /// The boulder's holds without a hold of the generation shown.
    let missing: Int
    /// The boulder's holds.
    let total: Int

    var body: some View {
        if let text = Self.text(missing: missing, total: total) {
            BWNotice(text: text)
        }
    }

    nonisolated static func text(missing: Int, total: Int) -> String? {
        guard missing > 0, total >= missing else {
            return nil
        }
        let rest = missing == 1 ? "other 1 was set on a hold that isn't" : "other \(missing) were set on holds that aren't"
        return "Only \(total - missing) of this boulder's \(total) holds can be shown on the wall as it was then — the "
            + "\(rest) on these photos."
    }
}
