import SwiftUI

/// The panel's head: what the panel is about, and the one button that leaves it. Over the map its grip changes the height.
struct GymMapPanelHead: View {
    let model: GymMapModel
    let showsGrip: Bool

    var body: some View {
        HStack(spacing: BWSpace.m) {
            if model.open != nil, model.tapped == nil, model.isListed, !model.isFiltering {
                icon("arrow.left", "Back", action: model.close)
            }
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(model.heading.title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                Text(model.heading.detail).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .allowsHitTesting(false)
            button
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

    private var grip: some View {
        Button {
            model.level = model.level.next
        } label: {
            Capsule()
                .fill(Color.bwTextSecondary.opacity(0.6))
                .frame(width: 40, height: 5)
                .padding(.top, 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Show more or less")
    }

    @ViewBuilder
    private var button: some View {
        if model.isFiltering {
            icon("xmark", "Close the filter", action: model.toggleFiltering)
        } else if let tapped = model.tapped {
            icon("xmark", "Close \(model.heading(of: tapped).title)", action: model.closeBoulder)
        } else if let open = model.open {
            if !model.isListed {
                icon("xmark", "Close \(open.name)", action: model.close)
            }
        } else if model.filter.isSet {
            Button("Clear") { model.narrow(GymMapFilter()) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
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
