import SwiftUI

/// A section's piece of the gym's map above its list, the boulders as dots that open them.
struct SectionMapView: View {
    let model: SectionMapModel
    let section: SectionBoulders
    /// The boulders the page's filter leaves.
    let shown: [SectionBoulder]
    /// The boulders have a page of their own.
    let opens: Bool
    /// Takes the place of opening the tapped boulder's page.
    var tapped: ((UUID) -> Void)? = nil
    /// The style or hold type the list is filtered to.
    var like: SectionTag?

    @State private var memo = GymMapWordMemo()
    @State private var isHeld = false
    @State private var width: CGFloat = 0
    @State private var page: CGFloat = 0
    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.pushWallRoute) private var push

    var body: some View {
        if let spot = model.spot(for: section),
           let picture = model.picture(of: shown, usesFont: prefersFont, like: like) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                stage(picture, name: section.name)
                    .frame(height: spot.height(width: width, page: page))
                    .clipShape(.rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.bwBorder, lineWidth: 1))
                if picture.dots.contains(where: \.isPale) {
                    Text("Pale dots are what climbers say.")
                        .bwFont(.secondary)
                        .foregroundStyle(.bwTextSecondary)
                }
                unplaced
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .onGeometryChange(for: CGFloat.self) { $0.bounds(of: .scrollView)?.width ?? 0 } action: { page = $0 }
        }
    }

    private func stage(_ picture: GymMapPicture, name: String) -> some View {
        ZStack(alignment: .topTrailing) {
            Color.bwMapGround
            GymMapCanvas(picture: picture, viewport: model.viewport, target: model.viewport, isHeld: isHeld, memo: memo)
                .animation(reducesMotion ? nil : .easeOut(duration: 0.24), value: model.flights)
                .accessibilityElement()
                .accessibilityLabel(label(name))
                .accessibilityIdentifier("section-map")
            GymMapTouches(model: model, isHeld: $isHeld, tap: tap, leavesOneFinger: true)
                .accessibilityHidden(true)
            if model.isAway {
                whole
            }
        }
        .onGeometryChange(for: CGSize.self, of: \.size) { model.resize($0) }
        // Taken down under two fingers, it would stay held and search no names again.
        .onDisappear { isHeld = false }
    }

    private func label(_ name: String) -> String {
        model.dots(of: section.boulders, usesFont: prefersFont).isEmpty
            ? "Map of \(name) and what is around it." : "Map of \(name) with its boulders. The list below has them all."
    }

    private var whole: some View {
        Button {
            model.showWhole()
        } label: {
            Text("Whole section")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .padding(.horizontal, BWSpace.xl)
                .frame(minHeight: 44)
                .background(.bwMapFloor, in: .rect(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.bwBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .padding(6)
    }

    @ViewBuilder
    private var unplaced: some View {
        let count = section.mayManage == true ? model.unplaced(in: section) : 0
        if count > 0 {
            Text("\(count == 1 ? "1 boulder has" : "\(count) boulders have") no place on the map yet")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private func tap(_ point: CGPoint) {
        let dots = model.dots(of: shown, usesFont: prefersFont)
        guard opens || tapped != nil, let dot = GymMapDot.nearest(dots, to: point, in: model.viewport) else {
            return
        }
        if let tapped {
            tapped(dot.id)
        } else {
            push(.sectionBoulder(gymId: model.gymId, sectionId: model.sectionId, boulderId: dot.id))
        }
    }
}
