import SwiftUI

/// The panel over the lower part of the map, as a part of the page and no system sheet: the tab bar has to
/// stay usable.
struct GymMapPanel<Content: View>: View {
    let model: GymMapModel
    @ViewBuilder let content: Content

    @State private var dragged: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.pushWallRoute) private var push

    var body: some View {
        let isShut = model.level == .low && dragged == nil
        VStack(spacing: 0) {
            GymMapPanelHead(model: model, showsGrip: true)
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { model.headHeight = $0 }
                .highPriorityGesture(drag)
            ScrollView {
                VStack(alignment: .leading, spacing: BWSpace.m) { content }
                    .padding(.horizontal, BWSpace.xl)
                    .padding(.top, BWSpace.xs)
                    .padding(.bottom, BWSpace.xxl)
            }
            .scrollDismissesKeyboard(.interactively)
            .holdsStillUnderLens()
            .opacity(isShut ? 0 : 1)
            .accessibilityHidden(isShut)
        }
        .frame(height: dragged ?? height(model.level), alignment: .top)
        .background(.bwBgSurface)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18))
        .shadow(color: .black.opacity(0.18), radius: 10, y: -3)
        .animation(reducesMotion ? nil : .easeOut(duration: 0.24), value: model.level)
    }

    private func height(_ level: GymMapLevel) -> CGFloat {
        level.height(stage: model.stage.height, head: model.headHeight)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .global)
            .onChanged { value in
                dragged = max(60, min(height(.full), height(model.level) - value.translation.height))
            }
            .onEnded { value in
                let went = -value.translation.height
                model.level = model.level.snapped(
                    ended: dragged ?? height(model.level), went: went, stage: model.stage.height, head: model.headHeight)
                dragged = nil
                opensTapped()
            }
    }

    /// A boulder in the panel dragged to the top opens its page; coming back, the panel stands at half height again.
    private func opensTapped() {
        guard model.level == .full, let boulder = model.tapped else {
            return
        }
        model.level = .half
        push(.sectionBoulder(gymId: model.gymId, sectionId: boulder.sectionId, boulderId: boulder.id))
    }
}
