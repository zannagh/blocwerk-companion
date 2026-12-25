import SwiftUI

/// One climb of "Your climbs here" on its way, as a queued go on a boulder's page: marked while it waits, with a × to
/// take it back. One that was sent but is not listed yet has no id to delete by.
struct QueuedClimbRow: View {
    let climb: QueuedGradeClimb
    let takeBack: () -> Void

    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        let grade = GradeScale.label(climb.grade, usesFont: prefersFont)
        HStack(spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Text(grade).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                ResultBadge(result: climb.type.rawValue)
                Spacer(minLength: 0)
                if climb.isWaiting {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundStyle(.bwTextSecondary)
                        .accessibilityLabel("Waiting to sync")
                }
                Text(ActivityFormat.formatted(climb.at, "EEE, d MMM, HH:mm"))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            .accessibilityElement(children: .combine)
            if climb.isWaiting {
                Button("Delete the waiting \(grade) climb", systemImage: "xmark", action: takeBack)
                    .labelStyle(.iconOnly)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.bwTextSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
                    .buttonStyle(.plain)
            }
        }
        .padding(.leading, BWSpace.m)
        .frame(minHeight: 44)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.sm))
    }
}
