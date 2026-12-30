/// The pages of a gym, in the web's order. A gym without a map has no page for one.
enum GymPageTab: String, CaseIterable, Identifiable, Sendable {
    case info, map, sections

    var id: Self { self }

    var title: String {
        switch self {
        case .info: "Info"
        case .map: "Map"
        case .sections: "Sections"
        }
    }

    static func all(hasMap: Bool) -> [GymPageTab] {
        hasMap ? allCases : [.info, .sections]
    }

    /// The page that shows: the one the reader turned to, else the map, else the sections.
    static func shown(_ asked: GymPageTab?, hasMap: Bool) -> GymPageTab {
        let page = asked ?? .map
        return page == .map && !hasMap ? .sections : page
    }
}
