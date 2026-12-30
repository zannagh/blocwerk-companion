import SwiftUI

/// The panel's head: what the panel is about, its name as the way to its page, and the one button that leaves it. Over the
/// map its grip changes the height.
struct GymMapPanelHead: View {
    let model: GymMapModel
    let showsGrip: Bool
    var raise: () -> Void = {}

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            if showsGrip, model.tapped != nil {
                Text("Drag up to open").bwFont(.caption).foregroundStyle(.bwTextSecondary).allowsHitTesting(false)
            }
            HStack(spacing: BWSpace.m) {
                if model.isList {
                    icon("arrow.left", "Back", action: model.close)
                }
                words
                button
            }
        }
        .padding(.horizontal, showsGrip ? BWSpace.xxl : 0)
        .padding(.top, showsGrip ? BWSpace.xxl : BWSpace.m)
        .padding(.bottom, BWSpace.m)
        .frame(minHeight: showsGrip ? 74 : nil)
        .background {
            if showsGrip {
                grip
            }
        }
    }

    @ViewBuilder
    private var words: some View {
        if let boulder = model.tapped {
            HoldColorDot(color: boulder.holdColor, size: 32).allowsHitTesting(false)
            name(model.heading.title, model.place(of: boulder),
                 to: .sectionBoulder(gymId: model.gymId, sectionId: boulder.sectionId, boulderId: boulder.id))
            grade(of: boulder).allowsHitTesting(false)
        } else if !model.isFiltering, let open = model.open {
            name(open.name, model.meta(open), to: .gymSection(gymId: model.gymId, sectionId: open.id))
        } else {
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                title(model.heading.title).accessibilityAddTraits(.isHeader)
                detail(model.heading.detail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .allowsHitTesting(false)
        }
    }

    private func name(_ words: String, _ below: String, to route: WallRoute) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: route) {
                title(words).underline().frame(minHeight: 32).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("gym-card-name")
            detail(below).allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(_ words: String) -> some View {
        Text(words).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading).lineLimit(2).multilineTextAlignment(.leading)
    }

    private func detail(_ words: String) -> some View {
        Text(words).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }

    @ViewBuilder
    private func grade(of boulder: GymMapBoulder) -> some View {
        if let level = model.reader.level(boulder.level) {
            BWGradePill(grade: level.name, isLevel: true)
        } else if let grade = model.reader.plain(grade: boulder.grade, level: boulder.level) {
            BWGradePill(grade: grade)
        }
    }

    private var grip: some View {
        Button(action: raise) {
            Capsule()
                .fill(Color.bwTextSecondary.opacity(0.6))
                .frame(width: 40, height: 5)
                .padding(.top, 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.tapped == nil ? "Show more or less" : "Open its page")
    }

    @ViewBuilder
    private var button: some View {
        if model.isFiltering {
            icon("xmark", "Close the filter", action: model.toggleFiltering)
        } else if model.tapped != nil {
            icon("xmark", "Close \(model.heading.title)", action: model.closeBoulder)
        } else if let open = model.open, !model.isList {
            icon("xmark", "Close \(open.name)", action: model.close)
        }
    }

    private func icon(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .foregroundStyle(.bwTextHeading)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
