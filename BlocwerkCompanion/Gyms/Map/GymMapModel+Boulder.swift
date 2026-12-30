import CoreGraphics
import Foundation

/// The boulder a tap on a dot opens in the panel: what it says, how it is logged, and where the map stands meanwhile.
extension GymMapModel {
    /// The tapped boulder, while it still hangs and is not filtered away.
    var tapped: GymMapBoulder? {
        tappedId.flatMap { id in shown.first { $0.id == id && matches($0) } }
    }

    /// The panel's head for the boulder: its name, and its grade, section and set day.
    func heading(of boulder: GymMapBoulder) -> (title: String, detail: String) {
        let name = boulder.name.trimmingCharacters(in: .whitespaces)
        let title = name.isEmpty ? (boulder.holdColor.map { "A \($0) boulder" } ?? "A boulder") : name
        let grade = reader.level(boulder.level).map { "Level \($0.name)" } ?? reader.plain(grade: boulder.grade, level: boulder.level)
        return (title, [grade, place(of: boulder)].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · "))
    }

    /// Its section and the day it was set, under its name in the panel; the grade stands beside them.
    func place(of boulder: GymMapBoulder) -> String {
        [sections.first { $0.id == boulder.sectionId }?.name, boulder.setOn.map { "Set \(SectionSet.text($0))" }]
            .compactMap(\.self).joined(separator: " · ")
    }

    /// A tap on a dot: the panel shows the boulder. No section opens and the map stays where it is, but for what the
    /// panel would cover.
    func openBoulder(_ dot: GymMapDot) {
        (tappedId, cameFromFilter) = (dot.id, isFiltering)
        isFiltering = false
        level = .half
        reveal(dot.at)
    }

    /// Closing leaves the map as the reader has it, and brings back the filter picker if the dot was tapped from it.
    func closeBoulder() {
        tappedId = nil
        isFiltering = cameFromFilter && isFilterable
        cameFromFilter = false
        level = mapOpenId != nil || isFiltering ? .half : .low
    }

    /// The panel's boulder is let go of when it is gone or the filter hides it.
    func closeBoulderIfHidden() {
        if tappedId != nil, tapped == nil {
            tappedId = nil
            level = mapOpenId != nil || isFiltering ? .half : .low
        }
    }

    /// Takes a log at once into the dot, before the instance has answered; the best one stays.
    func logged(_ type: AscentType, on id: UUID) {
        if Self.betters(type, loggedBest[id]) {
            loggedBest[id] = type
        }
        if let at = boulders.firstIndex(where: { $0.id == id }), Self.betters(type, boulders[at].myBest) {
            boulders[at].myBest = type
        }
        if let at = dayBoulders?.firstIndex(where: { $0.id == id }), Self.betters(type, dayBoulders?[at].myBest) {
            dayBoulders?[at].myBest = type
        }
    }

    /// Reads the map again without a word of it: a read that fails changes nothing, and what was logged here and may still
    /// wait to be sent stays on its dot.
    func refresh() async {
        guard let response = try? await service.map(of: gymId) else {
            return
        }
        boulders = response.boulders.map { boulder in
            guard let mine = loggedBest[boulder.id], Self.betters(mine, boulder.myBest) else {
                return boulder
            }
            var kept = boulder
            kept.myBest = mine
            return kept
        }
        takeDay()
    }

    private static func betters(_ type: AscentType, _ best: AscentType?) -> Bool {
        GymMapDot.checks(for: type) > GymMapDot.checks(for: best) || best == nil
    }

    /// Pans the map so that the dot does not lie under the panel.
    private func reveal(_ at: CGPoint) {
        let spot = viewport.screen(at)
        let (top, bottom) = (freeInsets.top, stage.height - covered - 24)
        let moved = spot.y > bottom ? bottom - spot.y : spot.y < top ? top - spot.y : 0
        guard moved != 0, stage.height > 0 else {
            return
        }
        pan(by: CGSize(width: 0, height: moved))
        flights += 1
    }
}
