import Foundation
import Observation
import SwiftUI

/// What a gym's map shows: the floor, the open section, the filter and the view. It stays while the page
/// does, so one comes back from a boulder to the same.
@MainActor
@Observable
final class GymMapModel {
    private(set) var floors: [GymMapFloor] = []
    var boulders: [GymMapBoulder] = []
    /// A visitor's boulders of the whole floor, with what a dot needs; empty from an older server.
    var overview: [GymMapBoulder] = []
    /// The first read has ended, with or without a map.
    private(set) var hasRead = false
    /// The last read failed.
    private(set) var failed = false
    /// The gym as it was on the day of a past session open for logging: its boulders in place of those hanging now.
    var day: GymDay? {
        didSet {
            takeDay()
            settle()
        }
    }
    /// The day's boulders as the map draws them; nil without a day.
    var dayBoulders: [GymMapBoulder]?
    /// The gym's open sections; one the map has and this does not is not shown.
    var sections: [GymSection] = [] {
        didSet { settle() }
    }
    /// The grades' names change with the scale: a range picked in the other one is let go.
    var usesFont = true {
        didSet {
            if usesFont != oldValue {
                (filter.from, filter.to) = (LevelFilter.kept(filter.from), LevelFilter.kept(filter.to))
            }
        }
    }
    /// Levels and grades are no bounds of each other: the range is let go with the choice.
    var seesLevels = true {
        didSet {
            if seesLevels != oldValue {
                (filter.from, filter.to, goneWords) = (nil, nil, nil)
                if hasReadFilter {
                    rereading = Task { await readFilterAgain() }
                }
            }
        }
    }
    @ObservationIgnored var rereading: Task<Void, Never>?
    var reader: GradeReader {
        GradeReader(usesFont: usesFont, seesLevels: seesLevels)
    }

    private(set) var floorId: UUID?
    private(set) var openId: UUID?
    /// The boulder a tap on its dot opened in the panel, for logging it without leaving the map.
    var tappedId: UUID?
    /// The filter picker was open when the dot was tapped.
    var cameFromFilter = false
    /// The reader's climbs that the boulders read do not have yet (`MarkQueue.climbs`).
    var waiting: [UUID: AscentType] = [:]
    /// When the read that is shown started.
    var readAt = Date.distantPast
    /// The open section stands on the page with the sections, in the list's place; the map shows nothing of it.
    var isList = false
    var isFiltering = false
    private(set) var filter = GymMapFilter()
    /// The kept filter's words while part of it is no longer in this gym: it was left out, and the page says so.
    private(set) var goneWords: String?
    var level = GymMapLevel.low

    var viewport = GymMapViewport()
    /// The view as it was last fitted; `isPart` when that was not the whole floor.
    var home: GymMapViewport?
    var isPart = false
    /// Counts the moves the app makes itself, which are animated; a finger's are not.
    var flights = 0

    /// The canvas, the panel's head over it, and whether the list stands beside instead, on a phone on its side.
    var stage = CGSize.zero
    var headHeight: CGFloat = 74 {
        didSet {
            // It grows with the text: a view nobody has moved makes room for it.
            if headHeight != oldValue, viewport == home {
                frame(animated: false)
            }
        }
    }
    /// How much a tapped boulder's part takes under the panel's head, as last measured.
    var boulderHeight: CGFloat = 90 {
        didSet {
            if boulderHeight != oldValue, tapped != nil, viewport == home {
                frame(animated: false)
            }
        }
    }
    var isBeside = false

    let gymId: UUID
    /// A visitor gets the boulders of one section at a time, and those of the floor as dots only: no filter.
    let isVisitor: Bool
    let service: any GymService
    let keeper: GymFilterKeeper
    let saveDelay: Duration
    /// What the reader left on this map: read once, and put on the map when the boulders it narrows are there.
    private var pending: GymMapFilter?
    private var hasReadFilter = false
    @ObservationIgnored var saving: Task<Void, Never>?
    /// What the sleeping save will keep; nil while none is waiting.
    @ObservationIgnored var unsaved: GymFilterMemory?

    init(
        gymId: UUID, service: any GymService, isVisitor: Bool = false, defaults: UserDefaults = .standard,
        saveDelay: Duration = .milliseconds(600)
    ) {
        self.gymId = gymId
        self.service = service
        self.isVisitor = isVisitor
        self.saveDelay = saveDelay
        keeper = GymFilterKeeper(gymId: gymId, service: service, defaults: defaults)
    }

    /// Without a map that has something drawn the gym's page is as it is without maps.
    var isShown: Bool { floors.contains(where: \.isDrawn) }

    var floor: GymMapFloor? {
        floors.first { $0.id == floorId } ?? floors.first(where: \.isDrawn)
    }

    /// The open section stands in the list, or nothing of the floor is drawn.
    var isListed: Bool { isList || floor?.isDrawn != true }

    /// The section that is open on the map.
    var mapOpenId: UUID? { isList ? nil : openId }

    /// The panel stands over the map: only for a section, a boulder or the filter.
    var hasCard: Bool { isFiltering || mapOpenId != nil || tapped != nil }

    /// A failed read keeps the map that is up.
    func load() async {
        do {
            let from = Date.now
            let response = try await service.map(of: gymId)
            (boulders, readAt) = (response?.boulders ?? [], from)
            takeDay()
            show(response?.map)
        } catch {
            guard !Task.isCancelled else {
                return
            }
            (failed, hasRead) = (true, true)
            settle()
        }
    }

    /// What the day shows of a boulder that still hangs: its styles.
    func takeDay() {
        let tags = Dictionary(boulders.map { ($0.id, $0.tags) }, uniquingKeysWith: { first, _ in first })
        dayBoulders = day?.mapBoulders(tags: tags)
    }

    /// The map as it was read.
    func show(_ map: GymMapDocument?) {
        (floors, failed, hasRead) = (map?.floors ?? [], false, true)
        settle()
    }

    /// What a visitor's read of a section found; late for a section that was left, it changes nothing.
    func take(_ standing: [GymMapBoulder], of sectionId: UUID) {
        if openId == sectionId {
            boulders = standing
        }
    }

    func open(_ sectionId: UUID, inList: Bool = false) {
        floorId = floorOf(sectionId)?.id ?? floor?.id
        (openId, isFiltering, tappedId, isList) = (sectionId, false, nil, inList)
        changed()
    }

    func close() {
        (openId, isList) = (nil, false)
        changed()
    }

    /// The section that is open in the list, on the map.
    func showOnMap() {
        isList = false
        changed()
    }

    /// The panel is dragged down: what it shows goes, one step at a time as with its cross.
    func leaveCard() {
        if isFiltering {
            toggleFiltering()
        } else if tapped != nil {
            closeBoulder()
        } else {
            close()
        }
    }

    func showFloor(_ id: UUID) {
        guard id != floor?.id else {
            return
        }
        (floorId, openId, tappedId, isList) = (id, nil, nil, false)
        changed(animated: false)
    }

    func toggleFiltering() {
        isFiltering.toggle()
        tappedId = nil
        changed()
    }

    /// The reader changed the filter: it is kept for the next visit once the picking rests.
    func narrow(_ to: GymMapFilter) {
        filter = to
        (pending, goneWords) = (nil, nil)
        closeBoulderIfHidden()
        remember()
    }

    /// When the page opens: the filter the reader left on this gym's map. Once; a filter picked meanwhile wins.
    func loadFilter() async {
        guard !isVisitor, !hasReadFilter else {
            return
        }
        hasReadFilter = true
        let kept = await keeper.read()
        if let kept, !kept.isEmpty, saving == nil {
            pending = GymMapFilter(kept)
            applyPending()
        }
    }

    /// The bounds kept for who now reads: the instance has a range of levels and one of grades apart.
    private func readFilterAgain() async {
        await flushFilter()
        let before = filter
        let kept = await keeper.read()
        if let kept, !kept.isEmpty, filter == before {
            pending = GymMapFilter(kept)
            applyPending()
        }
    }

    /// Without the colours and grades the gym no longer has, which are said: nothing would switch them off.
    private func applyPending() {
        guard let wanted = pending, hasRead, !sections.isEmpty else {
            return
        }
        pending = nil
        var kept = wanted
        (kept.from, kept.to) = (LevelFilter.merged(kept.from, in: levels), LevelFilter.merged(kept.to, in: levels))
        kept.dropGone(colors: colors, grades: grades, tags: tags)
        filter = kept
        goneWords = kept == wanted ? nil : wanted.words(names: LevelFilter.names(levels))
    }

    /// What is gone since the last read is let go of.
    private func settle() {
        guard !floors.isEmpty else {
            return
        }
        var moved = !floors.contains { $0.id == floorId }
        if moved {
            floorId = floors.first(where: \.isDrawn)?.id
        }
        if let openId, !sections.contains(where: { $0.id == openId }) {
            (self.openId, isList) = (nil, false)
            level = isFiltering ? .half : .low
            dropOthers()
            moved = true
        } else if let openId, let there = floorOf(openId), there.id != floorId {
            (floorId, moved) = (there.id, true)
        }
        filter.dropGone(colors: colors, grades: grades, tags: tags)
        applyPending()
        isFiltering = isFiltering && isFilterable
        closeBoulderIfHidden()
        if moved || home == nil {
            frame(animated: false)
        }
    }

    private func dropOthers() {
        if isVisitor {
            boulders.removeAll { $0.sectionId != openId }
        }
    }

    func changed(animated: Bool = true) {
        dropOthers()
        level = hasCard ? .half : .low
        frame(animated: animated)
    }
}
