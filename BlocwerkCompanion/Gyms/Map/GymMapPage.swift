import SwiftUI

/// A gym's page with its published map: the head, the floors, and the map with the panel over it, or the list.
struct GymMapPage<Head: View, Rest: View>: View {
    @Bindable var model: GymMapModel
    let service: any GymService
    let loads: Int
    let isLoggable: Bool
    var notices: [GymMapNotice] = []
    @ViewBuilder let head: Head
    /// The gym's page below its sections.
    @ViewBuilder let rest: Rest

    @Environment(\.verticalSizeClass) private var height
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if model.isListed {
                list
            } else if model.isBeside {
                // The head would leave the map no height: it stands beside it with the rest.
                HStack(spacing: 0) {
                    GymMapStage(model: model)
                    list.frame(width: 340).background(.bwBg)
                }
            } else {
                map
            }
        }
        .background(model.isListed ? Color.bwBg : .bwBgSurface)
        .onChange(of: height, initial: true) { model.isBeside = height == .compact }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                top()
                if let floor = model.floor, !floor.isDrawn {
                    Text("\(floor.name) has no map yet. Its sections are here as a list.")
                        .bwFont(.secondary)
                        .foregroundStyle(.bwTextSecondary)
                }
                GymMapPanelHead(model: model, showsGrip: false)
                content
            }
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, BWSpace.l)
            .padding(.top, BWSpace.s)
            .padding(.bottom, BWSpace.xxl)
        }
        .scrollDismissesKeyboard(.interactively)
        .holdsStillUnderLens()
    }

    private var map: some View {
        VStack(spacing: 0) {
            // Larger than this it would leave no map; the list shows it in full.
            top()
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .padding(.horizontal, BWSpace.l)
                .padding(.vertical, BWSpace.s)
                .background(.bwBg)
            ZStack(alignment: .bottom) {
                GymMapStage(model: model)
                GymMapPanel(model: model) { content }
            }
            // In a visitor's sheet no tab bar hides the shadow under the panel.
            .clipped()
        }
    }

    /// With large text the switch stands under the name.
    private func top() -> some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(alignment: .center, spacing: BWSpace.m))
        return VStack(alignment: .leading, spacing: BWSpace.m) {
            layout {
                VStack(alignment: .leading, spacing: BWSpace.xs) { head }
                    .frame(maxWidth: .infinity, alignment: .leading)
                Picker("Show as", selection: $model.isList) {
                    Text("Map").tag(false)
                    Text("List").tag(true)
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            if model.floors.count > 1 || model.isFilterable {
                GymMapFloorRow(model: model)
            }
            ForEach(notices, id: \.text) { BWNotice(text: $0.text, kind: $0.isError ? .danger : .info) }
            if let words = model.goneWords {
                GymMapKeptNote(words: words) { model.narrow(GymMapFilter()) }
            }
        }
    }

    private var content: some View {
        GymMapPanelContent(model: model, service: service, loads: loads, isLoggable: isLoggable) { rest }
    }
}
