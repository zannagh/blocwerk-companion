import SwiftUI

/// A gym's page: its head, and under it info, map and sections as pages to swipe between. The map opens first. On a phone
/// on its side the map stands beside one column that changes between the sections and the info.
struct GymPager<Head: View, Info: View, MapPage: View, Sections: View>: View {
    /// Nil where the gym has none to draw.
    let map: GymMapModel?
    @Binding var asked: GymPageTab?
    @ViewBuilder let head: Head
    @ViewBuilder let info: Info
    @ViewBuilder let mapPage: MapPage
    @ViewBuilder let sections: Sections

    @Environment(\.verticalSizeClass) private var height

    var body: some View {
        Group {
            if let map, height == .compact {
                beside(map)
            } else {
                pager
            }
        }
        .background(.bwBg)
        .onChange(of: height == .compact, initial: true) { _, isCompact in map?.isBeside = isCompact }
    }

    private var page: Binding<GymPageTab> {
        Binding { GymPageTab.shown(asked, hasMap: map != nil) } set: { asked = $0 }
    }

    private var pager: some View {
        let pages = GymPageTab.all(hasMap: map != nil)
        return VStack(spacing: 0) {
            top
            GymPageNames(pages: pages, page: page)
            TabView(selection: page) {
                ForEach(pages) { page in
                    content(of: page).tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .holdsStillUnderLens()
            BWPageDots(pages: pages, selection: page, title: \.title)
        }
    }

    @ViewBuilder
    private func content(of page: GymPageTab) -> some View {
        switch page {
        case .info: BWPage { info }
        case .map: mapPage
        case .sections: sections
        }
    }

    /// The head would leave the map no height: it stands in the column.
    private func beside(_ map: GymMapModel) -> some View {
        HStack(spacing: 0) {
            GymMapStage(model: map)
            VStack(spacing: 0) {
                if !map.hasCard {
                    top
                    GymPageNames(pages: [.sections, .info], page: Binding { asked == .info ? .info : .sections } set: { asked = $0 })
                }
                if map.hasCard {
                    mapPage
                } else if asked == .info {
                    BWPage { info }
                } else {
                    sections
                }
            }
            .frame(width: 340)
            .background(.bwBg)
        }
    }

    /// Larger text than this would leave the pages no room.
    private var top: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) { head }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .padding(.horizontal, BWSpace.xl)
            .padding(.vertical, BWSpace.s)
    }
}
