import SwiftUI

/// Above the Attempt, Send and Flash buttons while a past session is open: a red line where the ticks go into it, a plain
/// one where they count for today.
struct PastTickLine: View {
    let target: PastTickTarget

    var body: some View {
        if target.sessionId != nil {
            HStack(spacing: BWSpace.m) {
                Image(systemName: "circle.fill")
                    .font(.system(size: 9))
                    .accessibilityHidden(true)
                Text(target.line)
                    .bwFont(.secondary)
                Spacer(minLength: 0)
            }
            .foregroundStyle(.bwDangerText)
            .padding(BWSpace.l)
            .background(.bwDangerBg, in: .rect(cornerRadius: BWRadius.md))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("past-tick-line")
        } else {
            Text(target.line)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("past-tick-today")
        }
    }
}
