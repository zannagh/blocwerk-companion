import CoreGraphics
import Foundation
import SwiftUI

/// The sections, boulders and words of what is shown.
extension GymMapModel {
    /// The boulders of the sections that are listed.
    private var hanging: [GymMapBoulder] {
        let listed = Set(sections.map(\.id))
        return shown.filter { listed.contains($0.sectionId) }
    }

    var colors: [String] {
        let there = Set(hanging.compactMap(\.holdColor))
        return SectionColor.keys.filter(there.contains)
    }

    /// The gym's own grades that hang there; empty where it grades by Font and V.
    var levels: [BoulderLevel] {
        LevelFilter.there(hanging.map { reader.level($0.level) })
    }

    /// The bounds the filter offers, the easiest first: levels, else grades in the reader's scale.
    var grades: [String] {
        let levels = levels
        return levels.isEmpty
            ? GymMapFilter.grades(of: hanging.map(\.grade), usesFont: usesFont)
            : LevelFilter.offered(levels).map(LevelFilter.value)
    }

    var tags: [SectionTag] {
        SectionTag.offered(hanging.map(\.tags))
    }

    var isFilterable: Bool { !isVisitor && (!colors.isEmpty || !grades.isEmpty || !tags.isEmpty) }

    var open: GymSection? {
        sections.first { $0.id == openId }
    }

    func matches(_ boulder: GymMapBoulder) -> Bool {
        matcher()(boulder)
    }

    /// The filter as it stands, for a whole list: the gym's levels are sorted once, and only where a bound asks for them.
    func matcher() -> (GymMapBoulder) -> Bool {
        let (filter, usesFont) = (filter, usesFont)
        let scale = filter.from == nil && filter.to == nil ? [:] : LevelFilter.scale(levels)
        return { boulder in
            filter.matches(
                color: boulder.holdColor, grade: boulder.grade, usesFont: usesFont, tags: boulder.tags,
                level: boulder.level, levels: scale)
        }
    }

    func floorOf(_ sectionId: UUID) -> GymMapFloor? {
        floors.first { $0.sections.contains { $0.id == sectionId } }
    }

    /// What the legend, the floors' buttons, the sides and the panel leave of the canvas.
    var freeInsets: EdgeInsets {
        EdgeInsets(top: hasControls ? 96 : 38, leading: 10, bottom: covered + 10, trailing: 10)
    }

    /// The floors and the filter stand in a row over the floor while no panel is up. On a phone on its side they stand beside it.
    var hasControls: Bool {
        !hasCard && !isBeside && (floors.count > 1 || !isVisitor)
    }

    /// How much of the canvas the panel covers, at most half.
    var covered: CGFloat {
        guard hasCard else {
            return 0
        }
        let level = level == .full ? .half : level
        return isBeside ? 0 : min(height(of: level), stage.height * 0.7)
    }

    /// The panel's height at a level: over a boulder half is only what its buttons take.
    func height(of level: GymMapLevel) -> CGFloat {
        level.height(stage: stage.height, head: headHeight, content: panelContent)
    }

    /// Nil where the panel's half does not go by what it holds.
    var panelContent: CGFloat? {
        tapped == nil || isFiltering ? nil : boulderHeight
    }

    /// What hangs now, or hung on the day of the past session open for logging, with the climbs still to be sent.
    var shown: [GymMapBoulder] {
        let all = dayBoulders ?? boulders
        return waiting.isEmpty ? all : all.map { boulder in
            var boulder = boulder
            if let mine = waiting[boulder.id], mine.beats(boulder.myBest) {
                boulder.myBest = mine
            }
            return boulder
        }
    }

    func standing(in sectionId: UUID) -> [GymMapBoulder] {
        shown.filter { $0.sectionId == sectionId }
    }

    /// What the map draws of a section: a visitor's own read of the open section wins where there is one, else the
    /// floor's `overview`.
    func shown(in sectionId: UUID) -> [GymMapBoulder] {
        let own = standing(in: sectionId)
        return isVisitor && own.isEmpty ? overview.filter { $0.sectionId == sectionId } : own
    }

    /// The number under a section's name: signed in the ones sent or flashed of those shown, "11/21"; a visitor the
    /// boulders. Nil when it shows none.
    private func pillNumber(of shown: [GymMapBoulder], in section: GymSection) -> String? {
        if isVisitor {
            // The section's own count, as the web's card: boulders without a place and the open section's read do not move it.
            return section.boulderCount > 0 ? "\(section.boulderCount)" : nil
        }
        return shown.isEmpty ? nil : "\(shown.count { GymMapDot.checks(for: $0.myBest) > 0 })/\(shown.count)"
    }

    var matching: Int {
        hanging.count(where: matcher())
    }

    func matching(on floor: GymMapFloor) -> Int {
        let here = Set(floor.sections.map(\.id))
        let keeps = matcher()
        return hanging.count { here.contains($0.sectionId) && keeps($0) }
    }

    /// The floor's sections, the latest set first.
    var onFloor: [GymSection] {
        floor.map { sections(on: $0) } ?? []
    }

    func sections(on floor: GymMapFloor) -> [GymSection] {
        let here = Set(floor.sections.map(\.id))
        return Self.sorted(sections.filter { here.contains($0.id) })
    }

    /// Those on no floor at all.
    var offMap: [GymSection] {
        Self.sorted(sections.filter { floorOf($0.id) == nil })
    }

    /// Whether the open section can be shown on a floor.
    var isOpenDrawn: Bool {
        floors.contains { $0.sections.contains { $0.id == openId && $0.points != nil } }
    }

    /// Only boulders whose place lies inside their section as it is drawn now.
    func dots(of floor: GymMapFloor) -> [GymMapDot] {
        let listed = Set(sections.map(\.id))
        let keeps = matcher()
        return floor.sections.filter { listed.contains($0.id) }.flatMap { area -> [GymMapDot] in
            let ring = area.points?.map(\.cg) ?? []
            return shown(in: area.id).filter(keeps).compactMap { boulder in
                GymMapDot.hung(
                    boulder.id, in: area.id, at: boulder.place, inside: ring, holdColor: boulder.holdColor,
                    grade: reader.onDot(grade: boulder.grade, level: boulder.level), best: boulder.myBest,
                    isPale: GymMapDot.isPale(for: filter.like, on: boulder.tags))
            }
        }
    }

    /// What ages count from: the day of the past session whose gym is shown, else today.
    var asOf: CalendarDay {
        day?.day ?? .today()
    }

    /// The latest set of what hangs in the section; on a past day only the boulders that hung then count.
    func lastSet(of section: GymSection) -> CalendarDay? {
        day == nil ? section.lastSet : standing(in: section.id).compactMap(\.setOn).max()
    }

    /// How long before `today` (the shown day when none is given) the section was last set.
    func age(of section: GymSection, today: CalendarDay? = nil) -> GymMapAge {
        GymMapAge(days: GymMapAge.days(lastSet(of: section), today: today ?? asOf))
    }

    func picture(today: CalendarDay? = nil) -> GymMapPicture? {
        guard let floor else {
            return nil
        }
        let keeps = matcher()
        let patches = floor.sections.compactMap { area -> GymMapPatch? in
            guard let section = sections.first(where: { $0.id == area.id }), let points = area.points else {
                return nil
            }
            let left = shown(in: area.id).filter(keeps)
            return GymMapPatch(
                id: area.id, name: section.name, points: points.map(\.cg),
                age: age(of: section, today: today),
                isPale: filter.isSet && left.isEmpty, count: pillNumber(of: left, in: section))
        }
        return GymMapPicture(
            floorId: floor.id, outline: floor.outline?.map(\.cg), walls: floor.walls,
            labels: floor.labels, patches: patches, dots: dots(of: floor), open: mapOpenId, isFiltered: filter.isSet,
            mats: floor.mats, climbing: floor.climbing, stairs: floor.stairs, wholeScale: wholeScale(of: floor))
    }

    /// The scale at which the whole floor fits what the legend, the sides and the panel leave; with a section open it is
    /// still the whole floor's, not the section's.
    private func wholeScale(of floor: GymMapFloor) -> CGFloat {
        guard stage.width > 0 else {
            return 0
        }
        return GymMapViewport.fit(floor.bounds, in: stage, insets: freeInsets, most: 60).scale
    }

    func meta(_ section: GymSection, today: CalendarDay? = nil) -> String {
        let total = standing(in: section.id)
        return GymMapAge.meta(
            section, lastSet: lastSet(of: section), today: today ?? asOf, onPastDay: day != nil,
            matching: filter.isSet ? total.count(where: matcher()) : nil, of: total.count)
    }

    /// The panel's head: what it is about, and a line under it.
    var heading: (title: String, detail: String) {
        let here = floor.map { matching(on: $0) } ?? 0
        if isFiltering {
            return ("Filter", filter.isSet ? "\(SectionSet.count(matching)) in the gym, \(here) on this floor"
                : "Shows on the map where they hang")
        }
        if let tapped {
            return heading(of: tapped)
        }
        if let open {
            return (open.name, meta(open))
        }
        if filter.isSet {
            return (here == 1 ? "1 boulder here matches" : "\(here) boulders here match", filterWords)
        }
        let count = onFloor.count
        return (SectionSet.count(onFloor.reduce(0) { $0 + $1.boulderCount }),
                count == 0 ? "No sections on this floor yet" : count == 1 ? "1 section on this floor" : "\(count) sections on this floor")
    }

    var filterWords: String {
        filter.words(names: LevelFilter.names(levels)) + paleNote
    }

    /// Said while a pale dot is on the map.
    private var paleNote: String {
        let isPale = !isListed && floor.map { dots(of: $0).contains(where: \.isPale) } == true
        return isPale ? ". Pale dots are what climbers say." : ""
    }

    private static func sorted(_ sections: [GymSection]) -> [GymSection] {
        sections.sorted { a, b in
            let (x, y) = (a.lastSet ?? CalendarDay(year: 0, month: 1, day: 1), b.lastSet ?? CalendarDay(year: 0, month: 1, day: 1))
            return x != y ? x > y : a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }
}
