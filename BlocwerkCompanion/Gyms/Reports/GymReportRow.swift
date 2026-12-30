import SwiftUI

/// One report: what it is about, why, where and when, the reported text and the note, and what can be done.
struct GymReportRow: View {
    let gymId: UUID
    let report: GymReport
    let isBusy: Bool
    let keep: () -> Void
    let remove: () -> Void
    /// Asks whether to bar whoever it is by; nil for a moderator.
    var bar: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var textSize
    @State private var asksRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(report.kindWords).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text(facts).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let text = report.text, !text.isEmpty {
                Text("“\(text)”").bwFont(.body).foregroundStyle(.bwText)
            }
            if let note = report.note, !note.isEmpty {
                Text("Note: \(note)").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            if report.isOpen || (report.isRemoved && bar != nil) {
                layout { actions }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(isBusy)
                    .padding(.top, BWSpace.s)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
        .confirmationDialog(report.removeQuestion, isPresented: $asksRemove, titleVisibility: .visible) {
            Button(report.removeLabel, role: .destructive, action: remove)
        }
    }

    @ViewBuilder
    private var actions: some View {
        if report.isOpen, report.isBoulder {
            NavigationLink(
                "Open boulder", value: WallRoute.sectionBoulder(gymId: gymId, sectionId: nil, boulderId: report.targetId))
        }
        if report.isOpen {
            Button("Keep it", action: keep)
        }
        if let bar {
            Button("Bar from this gym", action: bar)
        }
        if report.isOpen {
            Button(report.removeLabel) { asksRemove = true }
        }
    }

    /// With large text one stands under the other, where a long one can wrap.
    private var layout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m)) : AnyLayout(FlowRow(spacing: BWSpace.m))
    }

    private var facts: String {
        [report.reasonWords, report.isOpen ? nil : report.status, report.sectionName, RelativeTime.text(report.createdAt)]
            .compactMap(\.self).joined(separator: " · ")
    }
}
