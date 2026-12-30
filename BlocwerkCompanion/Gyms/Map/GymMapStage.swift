import SwiftUI

/// The map with its legend, the floors and the filter, and the button back to the whole floor.
struct GymMapStage: View {
    let model: GymMapModel
    /// The map is one of the gym's pages: while the whole floor shows, one finger turns them.
    var turnsPages = false

    @State private var memo = GymMapWordMemo()
    @State private var isHeld = false
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.pushWallRoute) private var push

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.bwMapGround
            if let picture = model.picture() {
                GymMapCanvas(picture: picture, viewport: model.viewport, target: model.viewport, isHeld: isHeld, memo: memo)
                    .animation(reducesMotion ? nil : .easeOut(duration: 0.24), value: model.flights)
                    .accessibilityElement()
                    .accessibilityLabel("Map of \(model.floor?.name ?? ""). The same sections are on the page Sections.")
                    .accessibilityValue(model.heading.detail)
                    .accessibilityIdentifier("gym-map")
                GymMapTouches(
                    model: model, isHeld: $isHeld, tap: tap, doubleTap: zoomIn, leavesOneFinger: turnsPages && !model.isAway,
                    isInPager: turnsPages)
                .accessibilityHidden(true)
                if !picture.isFiltered, !picture.patches.isEmpty {
                    legend
                }
            }
            if !model.hasCard || model.isBeside {
                GymMapControls(model: model).padding(.top, 40)
            }
            if let floor = model.floor, !floor.isDrawn {
                Text("\(floor.name) has no map yet. Its sections are on the page Sections.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                    .padding(BWSpace.xl)
                    .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
                    .padding(BWSpace.xl)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if model.isAway {
                whole
            }
        }
        .clipped()
        .onGeometryChange(for: CGSize.self, of: \.size) { model.resize($0) }
    }

    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.xl) {
                ages
                if !model.isVisitor {
                    Spacer(minLength: 0)
                    Text("sent / boulders").foregroundStyle(.bwTextSecondary).fixedSize()
                }
            }
            HStack(spacing: BWSpace.xl) { ages }
            VStack(alignment: .leading, spacing: BWSpace.xs) { ages }
        }
        .bwFont(.caption)
        .foregroundStyle(.bwText)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, BWSpace.xl)
        .padding(.vertical, BWSpace.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwMapGround)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var ages: some View {
        age(.fresh, "this week")
        age(.month, "this month")
        age(.older, "older")
    }

    private func age(_ age: GymMapAge, _ words: String) -> some View {
        HStack(spacing: BWSpace.s) {
            GymMapAgeDot(age: age)
            Text(words).fixedSize()
        }
    }

    private var whole: some View {
        Button {
            model.frameWhole()
        } label: {
            Image(systemName: "viewfinder")
                .font(.title3)
                .foregroundStyle(.bwTextHeading)
                .frame(width: 46, height: 46)
                .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
                .shadow(color: .black.opacity(0.18), radius: 5, y: 2)
        }
        .buttonStyle(.plain)
        // Its symbol grows as far as the button holds it, as those of the other buttons over the map.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel("Show the whole floor")
        .padding(.trailing, BWSpace.l)
        .padding(.bottom, model.covered + BWSpace.l)
    }

    private func zoomIn(_ point: CGPoint) {
        withAnimation(reducesMotion ? nil : .easeOut(duration: 0.24)) { model.zoom(by: 2, around: point) }
    }

    private func tap(_ point: CGPoint) {
        if let dot = model.tap(point) {
            push(.sectionBoulder(gymId: model.gymId, sectionId: dot.sectionId, boulderId: dot.id))
        }
    }
}
