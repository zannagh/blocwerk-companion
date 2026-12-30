import Foundation
import Observation

/// "Finish", as the web's sheet: three questions, the statement, then sending, which saves where the photo is from and
/// whether every hold has an outline, and confirms the labels as the next version. The answers stay while the sheet is
/// closed, so that marking people loses nothing.
@MainActor
@Observable
final class TrainingFinishModel: Identifiable {
    private let projectId: UUID
    private let service: any WallTrainingService
    private let labels: TrainingLabelModel
    private let project: TrainingProject

    var everyHold: Bool?
    var person: Bool?
    var ownPhoto: Bool? {
        didSet {
            // "Somebody else" withdraws a stored "my own photo", so that nothing is sent that was not chosen.
            if ownPhoto == false && rights.source == .ownPhoto {
                rights.source = .notStated
            }
        }
    }
    var rights: TrainingRights
    private(set) var warnings: [String] = []
    private(set) var failure: String?
    private(set) var isSending = false
    /// The labels were saved from another page: these cannot be sent any more.
    private(set) var isStale = false

    /// The stamp the labels shown are at, and what they say about every hold; a send that stopped halfway moved them.
    private var stamp = 0
    private var savedEveryHold = false

    init(project: TrainingProject, labels: TrainingLabelModel) {
        projectId = project.id
        service = labels.service
        self.labels = labels
        self.project = project
        rights = project.rights
    }

    var openLicences: [String] { project.openLicences }
    var statement: String { project.statement }
    var holdCount: Int { labels.holds.count }

    /// Areas marked as a person, which are painted grey.
    var people: Int {
        labels.areas.count { $0.kind == .ignore && $0.reason == .person }
    }

    /// Asked each time the sheet opens: what to know before answering.
    func open() async {
        // "Every hold has an outline" was said about the labels as they were then.
        if stamp != labels.stamp {
            everyHold = nil
        }
        stamp = labels.stamp
        savedEveryHold = labels.wholeImageChecked
        isStale = false
        failure = nil
        everyHold = everyHold ?? (savedEveryHold ? true : nil)
        person = people > 0 ? true : person
        ownPhoto = ownPhoto ?? (rights.source == .notStated ? nil : rights.source == .ownPhoto)
        do {
            let check = try await service.check(projectId, everyHold: false)
            warnings = check.warnings
            failure = check.noRoom
        } catch is CancellationError {
            return
        } catch {
            failure = TrainingText.message(for: error)
        }
    }

    /// What is still to be answered, first things first; nil when the photo can be sent.
    var missing: String? {
        guard let everyHold else {
            return "Say whether every hold has an outline."
        }
        if !everyHold && isNothingChecked {
            return "Check at least one hold first: go through them and say which are right."
        }
        guard let person else {
            return "Say whether a person is in the photo."
        }
        if person && people == 0 {
            return "Mark every person first."
        }
        guard let ownPhoto else {
            return "Say who took the photo."
        }
        return ownPhoto ? nil : rights.missing
    }

    private var isNothingChecked: Bool {
        !savedEveryHold && (labels.draft?.unchecked.count ?? 0) >= holdCount
            && !labels.areas.contains { $0.kind == .checked && !$0.needsCheck }
    }

    /// Sends it; the version confirmed, or nil with the reason shown.
    func send() async -> String? {
        guard missing == nil, !isSending, !isStale, let everyHold, let ownPhoto else {
            return nil
        }
        isSending = true
        failure = nil
        defer { isSending = false }
        do {
            _ = try await service.saveRights(projectId, given(ownPhoto))
            if savedEveryHold != everyHold {
                let areas = TrainingAreasSave(stamp: stamp, areas: labels.areas, wholeImageChecked: everyHold)
                stamp = try await service.saveAreas(projectId, areas).stamp
                savedEveryHold = everyHold
                // The page goes on from this save, also when the confirm does not.
                await labels.load()
            }
            return "Version \(try await service.confirm(projectId, stamp: stamp).version) confirmed."
        } catch {
            return await afterRefusal(error)
        }
    }

    /// Sending says the statement: it is accepted with the version shown.
    private func given(_ isOwn: Bool) -> TrainingRights {
        var given = rights
        given.source = isOwn ? .ownPhoto : rights.source
        given.accepted = true
        given.statementVersion = project.statementVersion
        return given
    }

    /// A confirm whose answer was lost may have been taken, and labels saved elsewhere refuse it.
    private func afterRefusal(_ error: any Error) async -> String? {
        if let read = try? await service.project(projectId), read.state == "Confirmed" {
            return "Sent for training."
        }
        failure = TrainingText.message(for: error)
        if let draft = try? await service.draft(projectId), draft.stamp != stamp {
            isStale = true
            failure = TrainingText.savedMeanwhile
        }
        return nil
    }
}
