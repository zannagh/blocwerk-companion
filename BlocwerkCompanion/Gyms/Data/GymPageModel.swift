import Foundation
import Observation

/// One gym: its name and address, its sections and walls, and the reader's own climbs there.
@MainActor
@Observable
final class GymPageModel {
    /// The climbs shown until "Show more", so the walls below stay near.
    static let firstShown = 5

    private(set) var gym: Gym?
    /// The instance has no such gym, or hides it from this reader.
    private(set) var isMissing = false
    private(set) var error: String?
    private(set) var walls: [GymWall] = []
    private(set) var wallsError: String?
    private(set) var sections: [GymSection] = []
    private(set) var sectionsError: String?
    /// Nil where the instance has none.
    private(set) var settingPlan: GymSettingPlan?
    /// The read of the sections has ended, also with none or an error: only then does the page know where its grade pad goes.
    private(set) var hasReadSections = false
    /// Their read failed and there are none: a map with nothing to open would hide that.
    var lacksSections: Bool { sectionsError != nil && sections.isEmpty }
    private(set) var climbs: [GymClimb]?
    private(set) var climbsError: String?
    private(set) var isDeleting = false
    private var isStarring = false
    /// Counts the loads, so what the page reads beside this model is read again with it.
    private(set) var loads = 0
    var showsAll = false

    let gymId: UUID
    private let service: any GymService
    private let log: any ActivityService
    private let queue: MarkQueue?

    init(gymId: UUID, service: any GymService, log: any ActivityService, queue: MarkQueue? = nil) {
        self.queue = queue
        self.gymId = gymId
        self.service = service
        self.log = log
    }

    var shownClimbs: [GymClimb] {
        showsAll ? climbs ?? [] : Array((climbs ?? []).prefix(Self.firstShown))
    }

    var hasMoreClimbs: Bool {
        shownClimbs.count < (climbs?.count ?? 0)
    }

    /// The climbs of this gym kept on this iPhone, or sent and not read back yet.
    var queuedClimbs: [QueuedGradeClimb] {
        let listed = Set((climbs ?? []).compactMap(\.clientRequestId))
        return queue?.gradeClimbs(in: gymId).filter { !listed.contains($0.requestId) } ?? []
    }

    /// Takes a waiting climb out of the queue. The instance may have it all the same, if a try's answer was lost: after
    /// `readClimbs(quietly: true)` it then stands in the list, with its own delete.
    @discardableResult
    func takeBack(_ climb: QueuedGradeClimb) -> Bool {
        let isGone = queue?.cancel(climb.id) == true
        if !isGone {
            climbsError = "That climb is being sent or has been sent already. Delete it once it is in the list."
        }
        return isGone
    }

    /// An instance without stars shows none, once it has said so.
    var offersStars: Bool {
        GymRouteSupport.shared.isOffered(.favourite, by: service)
    }

    /// Stars the gym, or takes the star back, at once; put back when the instance does not take it. Nil, or the words of
    /// a refusal.
    func toggleStar() async -> String? {
        guard let current = gym, !isStarring else {
            return nil
        }
        isStarring = true
        defer { isStarring = false }
        let favourite = !current.isStarred
        gym?.isFavourite = favourite
        switch await service.star(gymId, favourite) {
        case .done:
            return nil
        case .unsupported:
            gym?.isFavourite = !favourite
            return nil
        case .failed(let words):
            gym?.isFavourite = !favourite
            return words
        }
    }

    func load() async {
        loads += 1
        async let climbs: Void = readClimbs()
        async let walls: Void = readWalls()
        async let sections: Void = readSections()
        async let plan: Void = readSettingPlan()
        do {
            let found = try await service.gym(gymId)
            (gym, isMissing, error) = (found, found == nil, nil)
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the gym")
            }
        }
        _ = await (climbs, walls, sections, plan)
    }

    /// `quietly` says nothing of a read that failed, as it does without a connection.
    func readClimbs(quietly: Bool = false) async {
        let started = Date.now
        do {
            climbs = try await service.climbs(in: gymId)
            climbsError = nil
            queue?.listedGradeClimbs(in: gymId, readStartedAt: started)
        } catch {
            if !Task.isCancelled, !quietly {
                climbsError = ActivityError.message(for: error, doing: "load your climbs here")
            }
        }
    }

    /// Deletes one of the reader's climbs; one the instance no longer has is gone already.
    func delete(_ climb: GymClimb) async {
        guard !isDeleting else {
            return
        }
        isDeleting = true
        defer { isDeleting = false }
        // Its answer may have been lost: sent again after the delete, it would be logged anew.
        if let kept = queuedMark(of: climb) {
            queue?.cancel(kept)
        }
        do {
            do {
                try await log.deleteClimb(climb.id, gymId: gymId)
            } catch APIError.status(404) {}
            climbs?.removeAll { $0.id == climb.id }
            climbsError = nil
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        } catch {
            climbsError = "The climb was not deleted. Please try again."
        }
    }

    private func queuedMark(of climb: GymClimb) -> UUID? {
        climb.clientRequestId.flatMap { key in queue?.gradeClimbs(in: gymId).first { $0.requestId == key }?.id }
    }

    /// An extra of the page: it stands without it, and an error keeps what is shown.
    private func readSettingPlan() async {
        do {
            settingPlan = try await service.settingPlan(of: gymId)
        } catch {}
    }

    /// An instance older than the sections shows the gym without them.
    private func readSections() async {
        do {
            sections = try await service.sections(of: gymId) ?? []
            (sectionsError, hasReadSections) = (nil, true)
        } catch {
            if !Task.isCancelled {
                sectionsError = ActivityError.message(for: error, doing: "load the sections")
                hasReadSections = true
            }
        }
    }

    private func readWalls() async {
        do {
            walls = try await service.walls(of: gymId)
            wallsError = nil
        } catch {
            if !Task.isCancelled {
                wallsError = ActivityError.message(for: error, doing: "load the walls")
            }
        }
    }
}
