import Foundation
import Observation

/// Adds boulders to a section, one after the other. Before one is added it shows what stands there that could be the same.
@MainActor
@Observable
final class SectionBoulderAddModel {
    var form: SectionBoulderForm
    private(set) var section: SectionBoulders?
    private(set) var isMissing = false
    /// Why the section could not be read.
    private(set) var loadError: String?
    /// The ones there that could be the same.
    private(set) var similar: [SectionBoulder] = []
    /// What was added here, the latest first.
    private(set) var added: [SectionBoulder] = []
    private(set) var isBusy = false
    /// Why the last one was not added.
    private(set) var error: String?

    /// The add that was not confirmed: sent again as it was, it keeps its key and is added once.
    @ObservationIgnored private var unsent: SectionBoulderInput?
    @ObservationIgnored private var mayHaveArrived = false
    /// Counts the questions for similar ones: an answer that was overtaken is dropped.
    @ObservationIgnored private var asked = 0
    private let gymId: UUID
    private let sectionId: UUID
    private let service: any GymService

    init(gymId: UUID, sectionId: UUID, usesFont: Bool, service: any GymService) {
        self.gymId = gymId
        self.sectionId = sectionId
        self.service = service
        form = SectionBoulderForm(usesFont: usesFont)
    }

    /// Whoever runs the gym sets the boulders, so they know the day.
    var dayIsKnown: Bool {
        section?.mayManage == true
    }

    /// Reads the section once: what is typed stays when the page appears again.
    func load(today: CalendarDay = .today()) async {
        guard section == nil else {
            return
        }
        do {
            let found = try await service.boulders(of: sectionId, in: gymId, archived: false)
            guard !Task.isCancelled, section == nil else {
                return
            }
            (section, isMissing, loadError) = (found, found == nil, nil)
            form.offer(found?.levels)
            if dayIsKnown {
                form.setOn = today
            }
            await askForTags(found)
        } catch {
            if !Task.isCancelled {
                loadError = ActivityError.message(for: error, doing: "load the section")
            }
        }
    }

    /// The form asks what a boulder is like only where the instance is known to have styles. An empty section does not
    /// say, so its archive is asked, quietly.
    private func askForTags(_ found: SectionBoulders?) async {
        note(found?.boulders ?? [])
        guard form.tagger == nil, found?.hasArchive == true else {
            return
        }
        let archive = try? await service.boulders(of: sectionId, in: gymId, archived: true)
        note(archive?.boulders ?? [])
    }

    private func note(_ boulders: [SectionBoulder]) {
        SectionTagSupport.note(boulders.map(\.tags), from: service.cacheIdentity)
        if section != nil, SectionTagSupport.isKnown(service.cacheIdentity) {
            form.tagger = dayIsKnown ? .gym : .climber
        }
    }

    /// Looks for boulders that could be the same, once colour and grade are there. Without an answer only the hint is missing.
    func look() async {
        asked += 1
        let mine = asked
        var found: [SectionBoulder] = []
        let (grade, levelId) = (form.grade.grade, form.levels == nil ? nil : form.levelId)
        if let color = form.color, grade != nil || levelId != nil {
            found = (try? await service.similar(
                grade: grade, levelId: levelId, holdColor: color, in: sectionId, of: gymId)) ?? []
        }
        if mine == asked {
            similar = found
        }
    }

    /// Adds the boulder and empties the form for the next one. Nil when it was not added.
    @discardableResult
    func add() async -> SectionBoulder? {
        guard !isBusy, form.isComplete, var boulder = form.input(requestId: UUID()) else {
            return nil
        }
        if let unsent, unsent.describesTheSame(as: boulder) {
            boulder = unsent
        } else {
            mayHaveArrived = false
        }
        let said = form.said
        (unsent, isBusy, error) = (boulder, true, nil)
        defer { isBusy = false }
        do {
            let done = try await service.add(boulder, to: sectionId, in: gymId)
            added.insert(done, at: 0)
            asked += 1
            (unsent, mayHaveArrived, similar) = (nil, false, [])
            form.next()
            note([done])
            await say(said, about: done.id)
            return done
        } catch {
            mayHaveArrived = GradeLogError.mayHaveArrived(error, before: mayHaveArrived)
            self.error = mayHaveArrived
                ? "No answer came, so the boulder may not be added. Please try again and change nothing here: then it won't be added twice."
                : SectionChangeError.message(for: error, failed: "The boulder was not added")
            // A refusal may say that the gym changed its levels: they are read again, the rest of the form stays.
            if case APIError.rejected = error {
                await readLevels()
            }
            return nil
        }
    }

    private func readLevels() async {
        if let found = try? await service.boulders(of: sectionId, in: gymId, archived: false) {
            form.offer(found.levels)
        }
    }

    /// The boulder is added by now: a vote that fails is said, and the next one goes on.
    private func say(_ said: SectionStyleChoice?, about boulderId: UUID) async {
        guard let said else {
            return
        }
        do {
            _ = try await service.say(said, about: boulderId, in: gymId)
        } catch {
            self.error = "Added, but what it is like was not saved. You can say it on its page."
        }
    }
}
