import SwiftUI

/// One boulder on the "Mark Variant" page: a tick (variants mode) or a choice (parent mode), its name, the web's note
/// on what moves, its grade, and Peek.
struct VariantRow: View {
    let choice: VariantChoice
    let asParent: Bool
    let isOn: Bool
    let toggle: () -> Void
    let peek: () -> Void

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Button(action: toggle) {
                HStack(spacing: BWSpace.m) {
                    Image(systemName: symbol)
                        .foregroundStyle(isOn ? Color.bwAccent : .bwTextSecondary)
                    VStack(alignment: .leading, spacing: BWSpace.xxs) {
                        Text(choice.name).bwFont(.body).foregroundStyle(.bwTextHeading)
                        if let note {
                            Text(note).bwFont(.small).foregroundStyle(.bwTextSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                    if let grade = choice.grade, !grade.isEmpty {
                        BWGradePill(grade: grade, isBadge: true)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isOn ? .isSelected : [])
            Button("Peek", action: peek)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("Peek at \(choice.name)")
        }
        .padding(.vertical, BWSpace.xs)
    }

    private var symbol: String {
        if asParent {
            return isOn ? "checkmark.square.fill" : "square"
        }
        return isOn ? "largecircle.fill.circle" : "circle"
    }

    /// The web's row notes.
    private var note: String? {
        if choice.isParent {
            return asParent ? "Parent of this boulder. Picking it makes this boulder the parent" : "Parent of this boulder"
        }
        if let parent = choice.parentName {
            return asParent ? "Moves here from \(parent)" : "Variant of \(parent), so \(parent) becomes the parent"
        }
        guard choice.variantCount > 0, asParent else {
            return nil
        }
        return "Its \(choice.variantCount) variant\(choice.variantCount == 1 ? "" : "s") move here too"
    }
}
