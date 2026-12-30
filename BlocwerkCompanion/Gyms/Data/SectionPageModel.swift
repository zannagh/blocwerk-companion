import Foundation
import Observation

/// One section of a gym: the boulders there now, or those that stood there before.
@MainActor
@Observable
final class SectionPageModel {
    var filter = SectionFilter()
    private(set) var section: SectionBoulders?
    /// When the read that is shown started.
    private(set) var readAt = Date.distantPast
    /// The disputed grades of the list: an extra, empty when they could not be read.
    private(set) var marks = GradeMarks()
    private(set) var isMissing = false
    private(set) var error: String?
    /// The instance has the boulder's own page, so a row leads there.
    private(set) var opensBoulders = false
    /// This section in the gym's setting plan, and whether the reader may change it.
    private(set) var plan: SectionPlan?
    private(set) var runsGym = false

    /// The instances that answered for a boulder, so they are not asked again.
    private static var answering: Set<String> = []

    private let gymId: UUID
    private let sectionId: UUID
    private let isArchive: Bool
    private let service: any GymService

    init(gymId: UUID, sectionId: UUID, isArchive: Bool, service: any GymService) {
        self.gymId = gymId
        self.sectionId = sectionId
        self.isArchive = isArchive
        self.service = service
    }

    /// With `day`, the boulders that hung then in place of those that hang now (not on the archive's page).
    func load(asOf day: GymDay? = nil) async {
        let from = Date.now
        do {
            var found = try await service.boulders(of: sectionId, in: gymId, archived: isArchive)
            if let day, !isArchive, let now = found {
                found = day.section(sectionId, named: now)
            }
            let opens = await answersForBoulders(found)
            guard !Task.isCancelled else {
                return
            }
            (section, opensBoulders, isMissing, error, readAt) = (found, opens, found == nil, nil, from)
            filter.dropGone(from: found?.boulders ?? [])
            SectionTagSupport.note(found?.boulders.map(\.tags) ?? [], from: service.cacheIdentity)
            await readPlan(for: day == nil ? found : nil)
            await readMarks(of: found?.boulders ?? [])
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the boulders")
            }
        }
    }

    /// Not on the archive's page, a closed section or a past day. An error keeps what is shown.
    private func readPlan(for found: SectionBoulders?) async {
        guard let found, !found.isClosed, !isArchive else {
            (plan, runsGym) = (nil, false)
            return
        }
        do {
            let read = try await service.settingPlan(of: gymId)
            if !Task.isCancelled {
                (plan, runsGym) = (read?.section(sectionId), read?.runs == true)
            }
        } catch {}
    }

    private func readMarks(of boulders: [SectionBoulder]) async {
        let found = boulders.isEmpty ? nil : try? await service.gradeDisputes(of: sectionId, in: gymId)
        if !Task.isCancelled {
            marks = GradeMarks(found ?? [], section: boulders)
        }
    }

    /// Asked with the first boulder of the list. An instance without the route says "not there"; anything else, an
    /// error too, leaves it to the boulder's page to say what is wrong.
    private func answersForBoulders(_ found: SectionBoulders?) async -> Bool {
        if Self.answering.contains(service.cacheIdentity) {
            return true
        }
        guard let first = found?.boulders.first else {
            return false
        }
        do {
            guard try await service.boulder(first.id, in: gymId) != nil else {
                return false
            }
        } catch {
            return true
        }
        Self.answering.insert(service.cacheIdentity)
        return true
    }
}
