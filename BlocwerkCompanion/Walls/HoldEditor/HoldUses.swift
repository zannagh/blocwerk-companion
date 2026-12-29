import Foundation

/// The boulders that use each hold, as the wall was read; their number is the web editor's count. Every boulder that is not
/// archived, drafts and historic ones too, once per hold, without the kickboard rule; holds linked across photos are one.
/// It says nothing about a hold that was not read with it. Beside that, the boulders that use each copy itself: a removal
/// touches only those.
struct HoldUses: Equatable, Sendable {
    private let uses: [UUID: [HoldUse]]
    /// Per hold without its twins.
    private let copyUses: [UUID: [HoldUse]]
    private let known: Set<UUID>

    init(uses: [UUID: [HoldUse]], copyUses: [UUID: [HoldUse]]? = nil, known: Set<UUID>) {
        // By name, once here: the card asks on every pass of its body.
        self.uses = uses.mapValues(Self.byName)
        self.copyUses = (copyUses ?? uses).mapValues(Self.byName)
        self.known = known
    }

    /// For fixtures and tests: that many current boulders with made-up names.
    init(counts: [UUID: Int], known: Set<UUID>) {
        let made = counts.mapValues { count in (0..<count).map { HoldUse(name: "Boulder \($0 + 1)", isHistoric: false) } }
        self.init(uses: made, known: known)
    }

    /// Nil without the boulders, and on several photos before the links are known: a number too low would mislead.
    init?(_ data: WallData, linkPairs: [[UUID]]?, photos: Int) {
        guard data.boulders != nil, let holds = data.holds, linkPairs != nil || photos <= 1 else {
            return nil
        }
        uses = Self.collect(data.visibleBoulders, pairs: linkPairs ?? [])
        copyUses = Self.collect(data.visibleBoulders, pairs: [])
        known = Set(holds.holds.map(\.id))
    }

    /// The most boulders any hold of the wall is part of.
    var most: Int {
        uses.values.map(\.count).max() ?? 0
    }

    func of(_ id: UUID) -> Int? {
        known.contains(id) ? uses[id]?.count ?? 0 : nil
    }

    /// The boulders of a hold by name; nil when the hold is not known.
    func boulders(of id: UUID) -> [HoldUse]? {
        named(id, in: uses)
    }

    /// As `boulders(of:)`, but only those that use this copy and not one linked to it.
    func boulders(ofCopy id: UUID) -> [HoldUse]? {
        named(id, in: copyUses)
    }

    private func named(_ id: UUID, in uses: [UUID: [HoldUse]]) -> [HoldUse]? {
        guard known.contains(id) else {
            return nil
        }
        return uses[id] ?? []
    }

    private static func byName(_ uses: [HoldUse]) -> [HoldUse] {
        uses.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func collect(_ boulders: [BouldersDocumentBoulder], pairs: [[UUID]]) -> [UUID: [HoldUse]] {
        let twins = HoldTwins(pairs: pairs)
        var uses: [UUID: [HoldUse]] = [:]
        for boulder in boulders where !boulder.isArchived {
            var use = HoldUse(
                name: boulder.name, isHistoric: boulder.isHistoric, id: boulder.id,
                grade: LapGrades.label(boulder.grade, lapGrades: boulder.lapGrades), isDraft: boulder.isDraft)
            for (hold, kind) in kinds(of: boulder, twins: twins) {
                use.kind = kind
                uses[hold, default: []].append(use)
            }
        }
        return uses
    }

    /// Each hold of the boulder once, with its twins; of what they are in it a top wins over a start, and a start over a
    /// plain one, as on the web.
    private static func kinds(of boulder: BouldersDocumentBoulder, twins: HoldTwins) -> [UUID: HoldKind] {
        var kinds: [UUID: HoldKind] = [:]
        for entry in boulder.holds {
            let kind = HoldKind(rawValue: entry.type) ?? .normal
            for hold in twins.group(of: entry.holdId) where rank(kind) >= rank(kinds[hold, default: .normal]) {
                kinds[hold] = kind
            }
        }
        return kinds
    }

    private static func rank(_ kind: HoldKind) -> Int {
        switch kind {
        case .normal: 0
        case .start: 1
        case .top: 2
        }
    }
}

extension EditedHold {
    /// Nil where it is not known. A hold added here and not saved is used by none.
    func uses(in uses: HoldUses?) -> Int? {
        isNew ? 0 : uses?.of(id)
    }

    /// As `uses(in:)`, with the boulders themselves.
    func boulders(in uses: HoldUses?) -> [HoldUse]? {
        isNew ? [] : uses?.boulders(of: id)
    }

    /// As `boulders(in:)`, of this copy alone.
    func copyBoulders(in uses: HoldUses?) -> [HoldUse]? {
        isNew ? [] : uses?.boulders(ofCopy: id)
    }
}
