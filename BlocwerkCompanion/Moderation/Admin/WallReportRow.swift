import SwiftUI

/// One report: what and whom it is about, why, the note and the reported text; Remove and Dismiss while it is open.
struct WallReportRow: View {
    let report: WallReport
    let isWorking: Bool
    let remove: () -> Void
    let dismiss: () -> Void

    @State private var confirmsRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack {
                Text(title).bwFont(.button).foregroundStyle(.bwTextHeading)
                Spacer(minLength: 0)
                BWBadge(text: report.status.lowercased(), kind: report.isOpen ? .warning : .info)
            }
            Text("\(report.reasonLabel) · \(RelativeTime.text(report.createdAt))")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if let snapshot = report.snapshot, !snapshot.isEmpty {
                Text("“\(snapshot)”").bwFont(.body).foregroundStyle(.bwText)
            }
            if let note = report.note, !note.isEmpty {
                Text("Note: \(note)").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            if report.isOpen {
                actions
            }
        }
        .bwCard(padding: BWSpace.xl)
        .confirmationDialog(removeQuestion, isPresented: $confirmsRemove, titleVisibility: .visible) {
            Button(report.removesContent ? "Remove" : "Mark handled", role: .destructive, action: remove)
        }
    }

    private var actions: some View {
        HStack(spacing: BWSpace.m) {
            Button(report.removesContent ? "Remove" : "Mark handled") { confirmsRemove = true }
                .buttonStyle(BWDangerButtonStyle(compact: true))
            Button("Dismiss", action: dismiss)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            if isWorking {
                ProgressView()
            }
        }
        .disabled(isWorking)
    }

    /// "Comment by Alex", "Person: Alex", "Boulder".
    private var title: String {
        let noun = report.reportKind.map { $0.noun.prefix(1).uppercased() + $0.noun.dropFirst() } ?? report.kind
        guard let name = report.targetUserName else {
            return noun
        }
        return report.reportKind == .person ? "\(noun): \(name)" : "\(noun) by \(name)"
    }

    private var removeQuestion: String {
        report.removesContent
            ? "Delete this \(report.reportKind?.noun ?? "item") for everyone?"
            : "Mark this report handled? Nothing is deleted: change the boulder or remove the member yourself."
    }
}
