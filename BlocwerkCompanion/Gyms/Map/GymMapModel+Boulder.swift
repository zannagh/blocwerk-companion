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
        let parts: [String?] = [
            boulder.grade.map { GradeScale.label($0, usesFont: usesFont) },
            sections.first { $0.id == boulder.sectionId }?.name,
            boulder.setOn.map { "Set \(SectionSet.text($0))" },
        ]
        return (title, parts.compactMap(\.self).joined(separator: " · "))
    }

    /// A tap on a dot: the panel shows the boulder. No section opens and the map stays where it is, but for what the
    /// panel would cover.
    func openBoulder(_ dot: GymMapDot) {
        (tappedId, isFiltering) = (dot.id, false)
        level = .half
        reveal(dot.at)
    }

    func closeBoulder() {
        tappedId = nil
        changed()
    }

    /// The panel's boulder is let go of when it is gone or the filter hides it.
    func closeBoulderIfHidden() {
        if tappedId != nil, tapped == nil {
            tappedId = nil
            level = openId != nil || isFiltering ? .half : .low
        }
    }

    /// Takes a log at once into the dot, before the instance has answered; the best one stays.
    func logged(_ type: AscentType, on id: UUID) {
        if let at = boulders.firstIndex(where: { $0.id == id }), Self.betters(type, boulders[at].myBest) {
            boulders[at].myBest = type
        }
        if let at = dayBoulders?.firstIndex(where: { $0.id == id }), Self.betters(type, dayBoulders?[at].myBest) {
            dayBoulders?[at].myBest = type
        }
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
