import Foundation
import Observation

/// The setter form, as the web's create, add-variant and revise pages: name, grade, the picked holds and their
/// roles, the rules and the styles. Saving builds a `BoulderDraft` for the queue.
@MainActor
@Observable
final class BoulderEditorModel {
    let wallId: UUID
    let mode: BoulderEditorMode
    private(set) var state = BoulderEditorState.loading
    private(set) var data: WallData?
    private(set) var grid: WallPanelGrid?
    private(set) var start: WallPanel?
    /// The boulder a variant starts from, by name (the variant notice).
    private(set) var variantOrigin: String?
    /// The boulder being revised is a draft ("Edit Draft").
    private(set) var isEditingDraft = false
    /// Holds of the revised boulder the wall no longer has (they cannot be kept).
    private(set) var missingHolds = 0
    /// The revise pre-selection's guesses still to confirm, how many there were, and its notes; nil `prefill`
    /// counts mean the documents' own pre-selection (an older instance, or the lineage could not be read).
    var guessed: Set<UUID> = []
    var guessedAtLoad = 0
    var splitCount = 0
    var unmappedCount: Int?
    /// A revise's boulder as it loaded, so the save sends only what changed; nil for a historic boulder, whose
    /// remap onto the current wall sends everything.
    private(set) var original: BoulderDraft?
    /// A revise's boulder as it was set, for "Hold to see original"; nil without an older state.
    var reference: BoulderOriginal?
    /// The source `reference` was read from (its cache identity).
    var referenceIdentity: String?

    var name = ""
    var grade: String?
    /// The grades of two and more laps as picked, kept while there is no grade (see `BoulderEditorModel+Laps`).
    var lapGrades: [String] = []
    /// The lap grades the form opened with: a revised boulder's, or those a variant starts with.
    private(set) var openedLapGrades: [String] = []
    /// The scale the grade picker shows, which the lap grades follow.
    var usesFont = true
    var kickboardFootholdsOn = true
    var handsFollowFeet = true
    var footColorOnly: String?
    var noMatch = false
    var customRule = ""
    var styles = 0
    /// The revised boulder's style names as loaded (see `BoulderEditorModel+Styles`).
    private(set) var loadedStyleNames: [String] = []
    /// The revised boulder's hold-type names as loaded (see `BoulderEditorModel+Styles`).
    private(set) var loadedHoldTypeNames: [String] = []
    /// The `BoulderHoldType` flags a revise sets (none: the holds decide).
    var holdTypes = 0
    /// The picked holds and their roles.
    private(set) var picks: [UUID: HoldRole] = [:]
    /// The "Setter(s)" card: the wall's members, those ticked, and whether the reader changed the ticks.
    var setterOptions: [WallMember] = []
    var selectedSetters: Set<UUID> = []
    var settersTouched = false
    /// The revised boulder's byline, shown above its setter ticks.
    private(set) var currentSetBy: String?
    /// The panel the picker shows, and every panel shown so far (a revise saves only once each panel with
    /// picks on it was looked at).
    private(set) var shownPanel: WallPanel?
    private(set) var seenPanels: Set<WallPanel> = []
    private let boulderId: UUID

    static let customRuleLimit = 200

    init(wallId: UUID, mode: BoulderEditorMode) {
        self.wallId = wallId
        self.mode = mode
        if case .revise(let id) = mode {
            boulderId = id
        } else {
            boulderId = UUID()
        }
    }

    var title: String {
        switch mode {
        case .create(nil): "Create Boulder"
        case .create: "Add Variant"
        case .revise: isEditingDraft ? "Edit Draft" : "Revise Boulder"
        }
    }

    var isRevise: Bool {
        if case .revise = mode {
            return true
        }
        return false
    }

    var canSaveDraft: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var canPublish: Bool {
        canSaveDraft && !picks.isEmpty
    }

    /// Shows the form's refusal instead of the form.
    func refuse(_ message: String) {
        state = .failed(message)
    }

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to set boulders.")
            return
        }
        do {
            prepare(with: try await source.wall(wallId))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(WallListModel.message(for: error))
        }
    }

    /// Fills the form from the wall: a new name, or the variant's origin, or the boulder being revised.
    func prepare(with wall: WallData) {
        data = wall
        let grid = WallPanelGrid(wall: wall.wall, holds: wall.holds)
        self.grid = grid
        state = .ready
        switch mode {
        case .create(nil):
            name = BoulderNames.generate(taken: takenNames)
        case .create(let originId?):
            guard let origin = wall.visibleBoulders.first(where: { $0.id == originId && !$0.isDraft }) else {
                name = BoulderNames.generate(taken: takenNames)
                break
            }
            variantOrigin = origin.name
            fill(from: origin, holds: wall.holds)
            name = BoulderNames.variant(of: origin.name, taken: takenNames)
        case .revise(let id):
            guard let boulder = wall.visibleBoulders.first(where: { $0.id == id }) else {
                state = .failed("This boulder no longer exists.")
                return
            }
            isEditingDraft = boulder.isDraft
            fill(from: boulder, holds: wall.holds)
            name = boulder.name
            currentSetBy = boulder.setBy
            original = boulder.isHistoric ? nil : baseline(of: boulder)
        }
        start = grid.start(for: Set(picks.keys))
        if let first = start ?? grid.first {
            show(first)
        }
    }

    /// Shows a panel in the picker and counts it as looked at.
    func show(_ panel: WallPanel) {
        shownPanel = panel
        seenPanels.insert(panel)
    }

    /// Picking a role confirms a guessed hold, as on the web.
    func choose(_ quadrant: HoldQuadrant, for holdId: UUID) {
        picks[holdId] = quadrant.role
        guessed.remove(holdId)
    }

    func remove(_ holdId: UUID) {
        picks[holdId] = nil
        guessed.remove(holdId)
    }

    /// Replaces the picks (the lineage pre-selection).
    func setPicks(_ picks: [UUID: HoldRole]) {
        self.picks = picks
    }

    func shuffleName() {
        name = BoulderNames.generate(taken: takenNames)
    }

    /// The names the wall's other boulders have, which a suggestion must avoid.
    var takenNames: [String] {
        (data?.visibleBoulders ?? []).filter { $0.id != boulderId }.map(\.name)
    }

    /// How many holds of a paint colour the wall has (the foot-colour swatches).
    func holdCount(colour key: String) -> Int {
        data?.holds?.holds.count { $0.color == key && !$0.kept } ?? 0
    }

    func draft(isDraft: Bool) -> BoulderDraft {
        let rule = customRule.trimmingCharacters(in: .whitespacesAndNewlines)
        var variantOf: UUID?
        if case .create(let origin) = mode, variantOrigin != nil {
            variantOf = origin
        }
        return BoulderDraft(
            id: boulderId, name: name.trimmingCharacters(in: .whitespaces), grade: grade, lapGrades: savedLapGrades, isDraft: isDraft,
            kickboardFootholdsOn: kickboardFootholdsOn, handsFollowFeet: handsFollowFeet,
            footColorOnly: footColorOnly, noMatch: noMatch, customRule: rule.isEmpty ? nil : String(rule.prefix(Self.customRuleLimit)),
            styles: styles,
            knownStyles: isRevise ? styleCatalog.known : nil,
            holdTypes: isRevise ? holdTypeKeys : nil,
            knownHoldTypes: isRevise ? holdTypeCatalog.known : nil,
            holds: picks.map { DraftHold(holdId: $0.key, type: $0.value.kind, usage: $0.value.usage) }
                .sorted { $0.holdId.uuidString < $1.holdId.uuidString },
            variantOf: variantOf,
            setters: setterList,
            confirmsHolds: guessed.count != guessedAtLoad ? true : nil)
    }

    /// The form's fields as loaded, with every hold the boulder has (one the wall lost counts as removed).
    private func baseline(of boulder: BouldersDocumentBoulder) -> BoulderDraft {
        var loaded = draft(isDraft: boulder.isDraft)
        loaded.holds = boulder.holds.map { hold in
            let role = HoldRole(hold)
            return DraftHold(holdId: hold.holdId, type: role.kind, usage: role.usage)
        }
        .sorted { $0.holdId.uuidString < $1.holdId.uuidString }
        return loaded
    }

    private func fill(from boulder: BouldersDocumentBoulder, holds: HoldsDocument?) {
        grade = boulder.grade
        openedLapGrades = boulder.lapGrades ?? []
        lapGrades = openedLapGrades
        kickboardFootholdsOn = boulder.kickboardFootholdsOn
        handsFollowFeet = boulder.handsFollowFeet
        footColorOnly = boulder.footColorOnly
        noMatch = boulder.noMatch
        customRule = boulder.customRule ?? ""
        loadedStyleNames = boulder.styles ?? []
        styles = styleCatalog.value(of: loadedStyleNames)
        loadedHoldTypeNames = BoulderFacetIndex.setHoldTypeNames(of: boulder)
        holdTypes = holdTypeCatalog.value(of: loadedHoldTypeNames)
        let onWall = Set(holds?.holds.map(\.id) ?? [])
        var picks: [UUID: HoldRole] = [:]
        for hold in boulder.holds where onWall.contains(hold.holdId) {
            picks[hold.holdId] = HoldRole(hold)
        }
        self.picks = picks
        missingHolds = Set(boulder.holds.map(\.holdId)).subtracting(onWall).count
    }
}
