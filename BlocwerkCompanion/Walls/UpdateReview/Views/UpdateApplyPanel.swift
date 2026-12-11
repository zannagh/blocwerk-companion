import SwiftUI

/// Below the review: what Apply does (the same numbers the promote reads), how many items stay open for the look-over,
/// the holds that moved, and Apply itself, asked first. It waits while answers are written or the summary is made
/// again, and says so. Discard throws the update away, asked first too.
struct UpdateApplyPanel: View {
    let apply: UpdateApplyModel
    let counts: ReviewCounts
    let unsaved: Int
    let writing: Bool
    let onApply: () -> Void
    let onDiscard: () -> Void

    @State private var asksApply = false
    @State private var asksDiscard = false

    var body: some View {
        if let summary = apply.summary {
            BWCard(title: "Apply") {
                numbers(summary)
                ReviewOpenLine(counts: counts)
                if !summary.movedHolds.isEmpty {
                    DisclosureGroup(ReviewCopy.plural(summary.movedHolds.count, "hold") + " moved") {
                        ForEach(Array(summary.movedHolds.prefix(40).enumerated()), id: \.offset) { _, moved in
                            Text(UpdateApplyCopy.movedLine(moved)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .bwFont(.secondary)
                }
                if let notice = apply.notice {
                    BWNotice(text: notice, kind: .warning)
                }
                Text(UpdateApplyCopy.note(unsaved: unsaved, writing: writing, run: apply.run, applying: apply.isApplying))
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
                applyButton(summary)
                Button("Discard this update", role: .destructive) { asksDiscard = true }
                    .bwFont(.compactButton).foregroundStyle(.bwDangerText).frame(minHeight: 44)
                    .disabled(apply.isApplying || apply.isDiscarding || writing)
            }
            .confirmationDialog(UpdateApplyCopy.applyLabel(summary), isPresented: $asksApply, titleVisibility: .visible) {
                Button(UpdateApplyCopy.applyLabel(summary), role: summary.fullRevision == nil ? nil : .destructive, action: onApply)
            } message: {
                Text(UpdateApplyCopy.question(summary, open: counts.open))
            }
            .confirmationDialog("Discard this update?", isPresented: $asksDiscard, titleVisibility: .visible) {
                Button("Discard", role: .destructive, action: onDiscard)
            } message: {
                Text(UpdateApplyCopy.discardQuestion)
            }
        }
    }

    @ViewBuilder
    private func applyButton(_ summary: RefreshSummary) -> some View {
        let label = UpdateApplyCopy.applyLabel(summary)
        if summary.fullRevision == nil {
            Button(label) { asksApply = true }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!apply.mayApply(writing: writing))
        } else {
            Button(label) { asksApply = true }
                .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                .disabled(!apply.mayApply(writing: writing))
        }
    }

    private func numbers(_ summary: RefreshSummary) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: BWSpace.s)], alignment: .leading, spacing: BWSpace.s) {
            ForEach(UpdateNumber.of(summary)) { number in
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(number.value)").bwFont(.stat).foregroundStyle(number.attention ? .bwWarningText : .bwTextHeading)
                    Text(number.label).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
