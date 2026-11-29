import SwiftUI

/// One activity row: on the wall the web's chip and "<author> <verb>", on a boulder its sentence; then when.
struct ActivityLogRow: View {
    let entry: ActivityEntry
    let onBoulder: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
            if !onBoulder {
                chip
            }
            Text(onBoulder ? ActivityText.boulderLine(entry) : ActivityText.wallLine(entry))
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(RelativeTime.text(entry.timestamp))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        .padding(.vertical, BWSpace.xs)
        .accessibilityElement(children: .combine)
    }

    private var chip: some View {
        let tone = ActivityText.tone(entry.type)
        return Text(ActivityText.chip(entry.type))
            .bwFont(.chip)
            .foregroundStyle(tone?.foreground ?? .bwTextSecondary)
            .padding(.horizontal, BWSpace.s)
            .padding(.vertical, BWSpace.xxs)
            .background(tone?.background ?? .bwBgSurfaceAlt, in: .capsule)
    }
}
