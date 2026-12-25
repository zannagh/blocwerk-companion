import SwiftUI

/// A section of the list: its head, its group buttons, then its lines, twenty at a time.
struct LookOverSectionView<Line: View>: View {
    let section: LookOverSection
    let ask: (LookOverGroupAction) -> Void
    @ViewBuilder let line: (LookOverFinding) -> Line

    @State private var shown = 20

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            head
            ForEach(section.actions) { action in
                if let title = ownTitle(action) {
                    Text(title).bwFont(.caption).foregroundStyle(.bwTextSecondary)
                }
                Button(action.label) { ask(action) }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                    .accessibilityIdentifier(identifier(action))
            }
            // Not lazy: a lazy stack guesses the height of an open line and leaves a gap. The pictures wait until seen.
            ForEach(section.findings.prefix(shown)) { finding in
                Divider()
                line(finding)
            }
            if section.findings.count > shown {
                let left = section.findings.count - shown
                Button("Show \(min(20, left)) more (\(left) left)") { shown += 20 }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private var head: some View {
        AdaptiveRow {
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(section.title)
                    .bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                    .accessibilityAddTraits(.isHeader)
                if let sub = section.sub {
                    Text(sub).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let pill = section.pill {
                BWBadge(text: pill, kind: section.openCount > 0 ? .danger : .success)
            }
        }
    }

    /// The title of a group inside the missing holds' section, above the first of its buttons.
    private func ownTitle(_ action: LookOverGroupAction) -> String? {
        let first = section.actions.first { $0.section == action.section }
        return section.title == LookOverCopy.missingTitle && action.section != section.title && first == action ? action.section : nil
    }

    private func identifier(_ action: LookOverGroupAction) -> String {
        let scope = action.request.onlyWithoutBoulders ? "-unused" : ""
        return "group-\(action.kind.rawValue)-\(action.request.kind ?? "any")\(scope)"
    }
}
