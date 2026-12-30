import Foundation
import Observation

/// One training project, as the web's project page: its facts, name and source statement while a draft, its versions
/// with "Edit labels" and "Withdraw", and deleting it. Each change answers the project as the instance has it then.
@MainActor
@Observable
final class WallTrainingProjectModel {
    let id: UUID
    /// The account may add work (switched on); otherwise the page offers looking and deleting only.
    let isEnabled: Bool
    /// The notice is still to read: looking and deleting only.
    let needsNotice: Bool
    private let service: any WallTrainingService
    private(set) var project: TrainingProject?
    private(set) var versions: [TrainingVersion] = []
    private(set) var isBusy = false
    private(set) var isDeleted = false
    private(set) var notice: String?
    private(set) var failure: String?

    init(id: UUID, isEnabled: Bool, needsNotice: Bool = false, service: any WallTrainingService) {
        self.id = id
        self.isEnabled = isEnabled
        self.needsNotice = needsNotice
        self.service = service
    }

    /// Name and source can be changed: a draft, while switched on.
    var isEditable: Bool {
        isEnabled && !needsNotice && project?.isDraft == true
    }

    /// "Edit labels" on a confirmed project, while switched on.
    var canEditAgain: Bool {
        isEnabled && !needsNotice && project?.state == "Confirmed"
    }

    func load() async {
        do {
            async let read = service.project(id)
            async let list = service.versions(id)
            (project, versions) = try await (read, list)
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = TrainingText.message(for: error)
        }
    }

    func rename(_ title: String) async {
        await change("Name saved.") { try await $0.rename(id, title: title.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    func saveRights(_ rights: TrainingRights) async {
        await change("Source saved.") { try await $0.saveRights(id, rights) }
    }

    func editAgain() async {
        await change(nil) { try await $0.editAgain(id) }
    }

    func withdraw() async {
        await change(nil) { try await $0.withdraw(id) }
    }

    func delete() async {
        guard !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await service.delete(id)
            isDeleted = true
        } catch {
            failure = TrainingText.message(for: error)
        }
    }

    /// One change at a time; the project and its versions are read from the answer and again after it.
    private func change(_ done: String?, _ call: (any WallTrainingService) async throws -> TrainingProject) async {
        guard !isBusy else {
            return
        }
        isBusy = true
        notice = nil
        failure = nil
        defer { isBusy = false }
        do {
            project = try await call(service)
            versions = (try? await service.versions(id)) ?? versions
            notice = done
        } catch {
            failure = TrainingText.message(for: error)
        }
    }
}
