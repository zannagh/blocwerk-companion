import SwiftUI

/// One row of the wall's activity: the web's chip, "<author> <verb>", then when.
struct ActivityLogRow: View {
    let entry: ActivityEntry

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
            chip
            Text(ActivityText.wallLine(entry))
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
