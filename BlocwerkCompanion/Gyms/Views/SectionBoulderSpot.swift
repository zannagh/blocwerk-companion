import SwiftUI

/// "Place on the map" in a boulder's form: a tap inside the section says where it stands. The others there show as dots.
/// Nothing where the published map does not draw the section.
struct SectionBoulderSpot: View {
    @Binding var form: SectionBoulderForm
    let model: SectionSpotModel
    /// What was added since the section was read.
    let added: [SectionBoulder]

    @State private var memo = GymMapWordMemo()
    @State private var isHeld = false
    @State private var width: CGFloat = 0
    @State private var page: CGFloat = 0
    @Environment(\.gradeReader) private var reader
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        if let spot = model.map.spot, let picture = model.map.picture(of: model.others(and: added), reader: reader) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Place on the map")
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text("Tap where it stands, if you like. Everybody who sees the boulder sees it there.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                stage(picture, floor: spot.floor.name)
                    .frame(height: spot.height(width: width, page: page))
                    .clipShape(.rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.bwBorder, lineWidth: 1))
                // Also where a newer map left a tapped place outside: it would be refused until it is moved or taken off.
                if place != nil || (form.placeWasTouched && form.place != nil) {
                    Button("Take it off the map") { form.put(nil) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .onGeometryChange(for: CGFloat.self) { $0.bounds(of: .scrollView)?.width ?? 0 } action: { page = $0 }
        } else if form.placeWasTouched && form.place != nil {
            // The section left the map after a tap: that place would be refused until it is taken off.
            Button("Take it off the map") { form.put(nil) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private var place: GymMapPoint? {
        model.inside(form.place)
    }

    private func stage(_ picture: GymMapPicture, floor: String) -> some View {
        let viewport = model.map.viewport
        let motion: Animation? = reducesMotion ? nil : .easeOut(duration: 0.24)
        return ZStack(alignment: .topTrailing) {
            Color.bwMapGround
            GymMapCanvas(picture: picture, viewport: viewport, target: viewport, isHeld: isHeld, memo: memo)
                .animation(motion, value: model.map.flights)
                .accessibilityElement()
                .accessibilityLabel("Map of \(floor). Tap inside the section where the boulder stands.")
                .accessibilityIdentifier("boulder-spot")
            GymMapTouches(model: model.map, isHeld: $isHeld, tap: tap, leavesOneFinger: true)
                .accessibilityHidden(true)
            if let place {
                mark
                    .position(viewport.screen(place.cg))
                    .animation(motion, value: model.map.flights)
                    .allowsHitTesting(false)
            }
            if model.map.isAway {
                WholeSectionButton(model: model.map)
            }
        }
        .onGeometryChange(for: CGSize.self, of: \.size) { model.map.resize($0) }
        // Taken down under two fingers, it would stay held and search no names again.
        .onDisappear { isHeld = false }
    }

    /// In the colour picked, grey before one is, with a ring that the other dots don't have.
    private var mark: some View {
        ZStack {
            Circle().fill(.gray)
            HoldColorDot(color: form.color, size: 24)
        }
        .frame(width: 24, height: 24)
        .padding(4)
        .background(.bwAccentFill, in: .circle)
        .accessibilityLabel("The boulder's place")
        .accessibilityIdentifier("boulder-place")
    }

    private func tap(_ point: CGPoint) {
        if isEnabled, let place = model.place(at: point) {
            form.put(place)
        }
    }
}
