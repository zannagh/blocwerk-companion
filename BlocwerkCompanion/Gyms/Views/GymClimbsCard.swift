import SwiftUI

/// The reader's own climbs in the gym, newest first, each with a way to delete it. Those on their way stand on top.
struct GymClimbsCard: View {
    let model: GymPageModel

    /// Asked about before it is deleted.
    @State private var doomed: GymClimb?
    @State private var taps = DeleteTaps()

    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Your climbs here")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            if let error = model.climbsError {
                BWNotice(text: error, kind: .danger)
            }
            if let climbs = model.climbs, climbs.isEmpty, model.queuedClimbs.isEmpty {
                Text("Nothing logged yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            ForEach(model.queuedClimbs) { climb in QueuedClimbRow(climb: climb) { taps.take { model.takeBack(climb) } } }
            ForEach(model.shownClimbs) { climb in row(climb) }
            if model.hasMoreClimbs {
                Button("Show more") { model.showsAll = true }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        .onChange(of: model.queuedClimbs.map(\.id)) { taps.listMoved() }
        .confirmationDialog(
            "Delete this climb?", isPresented: Binding(get: { doomed != nil }, set: { if !$0 { doomed = nil } }),
            titleVisibility: .visible, presenting: doomed
        ) { climb in
            Button("Delete \(GradeScale.label(climb.grade, usesFont: prefersFont)) · \(climb.type.rawValue)", role: .destructive) {
                Task { await model.delete(climb) }
            }
        }
    }

    private func row(_ climb: GymClimb) -> some View {
        let grade = GradeScale.label(climb.grade, usesFont: prefersFont)
        return HStack(spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Text(grade).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                ResultBadge(result: climb.type.rawValue)
                Spacer(minLength: 0)
                Text(ActivityFormat.formatted(climb.loggedAt, "EEE, d MMM, HH:mm"))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            .accessibilityElement(children: .combine)
            Button { doomed = climb } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.bwTextSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(model.isDeleting)
            .accessibilityLabel("Delete the \(grade) climb")
        }
        .padding(.leading, BWSpace.m)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.sm))
    }
}
