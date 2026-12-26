import Foundation

extension DebugLaunch {
    /// `-bwHoldChanges YES`: the hold editor's fixtures show a wall that has just had an update.
    static var hasHoldChanges: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwHoldChanges")
        #else
        false
        #endif
    }

    /// `-bwPlainMember YES`: the fixtures are read by a member who may not edit holds.
    static var isPlainMember: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwPlainMember")
        #else
        false
        #endif
    }

    /// `-bwModerator YES`: the fixtures are read by a moderator, who edits holds but is no admin.
    static var isModerator: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwModerator")
        #else
        false
        #endif
    }

    /// The reader's role on the sample walls.
    static var adminSampleRole: WallRole {
        maintenanceSample || isPlainMember ? .member : isModerator ? .moderator : .admin
    }

    /// 70 holds in rows over the whole photo, up to its edges; half of them changed, of every kind. Every tenth is
    /// large, and some are so small that they get no sign. The new ones and every fifth have a proposed colour, every third has
    /// a name, one of them a long one. Some have no colour, some a grip type, some a pull direction; one large one has a pocket.
    static var changedHolds: [PanelHold] {
        (0..<70).map { index in
            let radius = index % 10 == 3 ? 0.05 : index % 7 == 5 ? 0.006 : 0.018
            let color: String? = index % 6 == 4 && index % 8 != 0 ? nil : ["blue", "red", "yellow", "green"][index % 4]
            let name = index % 3 == 0 ? ["Big jug", "Crimp", "Sloper", "Pinch"][index / 3 % 4] : nil
            return PanelHold(
                id: UUID(uuidString: String(format: "7a000000-0000-4000-8000-%012d", index)) ?? UUID(),
                x: 0.04 + Double(index % 10) * 0.1, y: 0.02 + Double(index / 10) * 0.16, radius: radius, shapePoints: index == 53 ? ring(0.05) : nil,
                color: color, hasProposedColor: color != nil && (index % 8 == 0 || index % 5 == 1), category: "Hand", material: nil,
                handType: index % 3 == 1 ? "Crimp" : nil, isOnKickboard: false, needsReview: index % 8 == 5, isVirtual: index == 2,
                markedChanged: index % 8 == 5,
                pull: index % 5 == 0 || index == 53 ? DocumentPoint(dx: index % 4 == 1 ? 0.03 : -0.02, dy: 0.04) : nil,
                change: change(at: index),
                name: index == 8 ? "The long yellow jug under the left end of the roof" : name,
                shapeHoles: index == 53 ? [ring(0.02)] : nil)
        }
    }

    /// Eight corners around a hold's centre.
    private static func ring(_ radius: Double) -> [DocumentPoint] {
        (0..<8).map { DocumentPoint(dx: radius * cos(Double($0) * .pi / 4), dy: radius * sin(Double($0) * .pi / 4)) }
    }

    /// What the boulders do with those holds: every step of "Usage", and none.
    static var changedUses: HoldUses {
        let ids = changedHolds.map(\.id)
        let counts = ids.indices.map { (ids[$0], [0, 1, 2, 3, 4, 5, 6, 9][($0 + $0 / 8) % 8]) }
        return HoldUses(counts: Dictionary(uniqueKeysWithValues: counts), known: Set(ids))
    }

    private static func change(at index: Int) -> PanelHoldChange? {
        switch index % 8 {
        case 0: PanelHoldChange(kind: .new, text: PanelHoldChange.newText)
        case 3: PanelHoldChange(kind: .moved, text: "Moved 6 cm")
        case 5: PanelHoldChange(kind: .changed, text: "Marked as changed")
        case 6: PanelHoldChange(kind: .notFound, text: "Not found by the last update")
        default: nil
        }
    }
}
