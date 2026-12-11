import Foundation
import Testing
@testable import Blocwerk

/// Wall Training's list and project pages: what they allow, and how a refusal reads.
@MainActor
struct WallTrainingTests {
    @Test func aSwitchedOnUserUploadsAndTheNewProjectIsListed() async {
        let service = FakeWallTrainingService()
        let model = WallTrainingListModel(service: service)
        await model.load()
        #expect(model.canUpload && model.overview?.projects.isEmpty == true)

        let id = await model.upload(Data([0xFF, 0xD8]))
        #expect(id != nil && model.overview?.projects.first?.id == id && model.overview?.usage?.projects == 1)
    }

    @Test func aSwitchedOffUserCannotUploadButSeesTheirProjects() async {
        let service = FakeWallTrainingService()
        let id = try? await service.upload(Data())
        service.state.withLock { $0.enabled = false }
        let model = WallTrainingListModel(service: service)
        await model.load()
        #expect(model.overview?.visible == true && !model.canUpload)
        #expect(await model.upload(Data()) == nil)
        #expect(model.overview?.projects.map(\.id) == [id].compactMap { $0 })
        #expect(service.state.withLock { $0.uploads } == 1)
    }

    @Test func anInstanceWithoutTheRoutesSaysSoAndShowsNothing() async {
        let model = WallTrainingListModel(service: RefusingTrainingService())
        await model.load()
        #expect(model.overview == .hidden)
        #expect(model.failure == "Wall Training is not available from the app on this instance, or the project is gone.")
    }

    @Test func aDraftIsRenamedAndItsSourceStated() async throws {
        let service = FakeWallTrainingService()
        let id = try await service.upload(Data())
        let model = WallTrainingProjectModel(id: id, isEnabled: true, service: service)
        await model.load()
        #expect(model.isEditable && !model.canEditAgain && model.project?.rightsMissing != nil)

        await model.rename("  Moonboard  ")
        #expect(model.project?.title == "Moonboard" && model.notice == "Name saved.")

        await model.saveRights(TrainingRights(source: .ownPhoto, detail: nil, licenceName: nil, licenceText: nil, authorCredit: nil, accepted: true))
        #expect(model.project?.rights.source == .ownPhoto && model.project?.rightsMissing == nil && model.notice == "Source saved.")
    }

    @Test func aConfirmedProjectOffersEditingAgainOnlyWhileSwitchedOn() async throws {
        let service = FakeWallTrainingService()
        let id = UUID()
        service.state.withLock { $0.projects = [FakeWallTrainingService.project(id, state: "Confirmed")] }
        let off = WallTrainingProjectModel(id: id, isEnabled: false, service: service)
        await off.load()
        #expect(!off.isEditable && !off.canEditAgain)

        let on = WallTrainingProjectModel(id: id, isEnabled: true, service: service)
        await on.load()
        #expect(on.canEditAgain && !on.isEditable)
        await on.editAgain()
        #expect(on.project?.isDraft == true && on.isEditable)
    }

    @Test func aRefusalShowsTheInstancesSentenceAndDeleteLeaves() async throws {
        let service = FakeWallTrainingService()
        let id = try await service.upload(Data())
        let model = WallTrainingProjectModel(id: id, isEnabled: true, service: service)
        await model.load()
        service.state.withLock { $0.refusal = "This project can no longer be changed." }
        await model.rename("Later")
        #expect(model.failure == "This project can no longer be changed." && model.project?.title == "Spraywall")

        await model.delete()
        #expect(model.isDeleted && service.state.withLock { $0.projects.isEmpty })
    }

    @Test func versionsReadAsTheWebWordsThem() {
        let version = { (approved: Bool, rejected: Bool, withdrawn: Bool) in
            TrainingVersion(id: UUID(), version: 1, confirmedAt: .now, approved: approved, rejected: rejected, withdrawn: withdrawn).status
        }
        #expect(version(false, false, false) == "waiting for an administrator")
        #expect(version(true, false, false) == "approved for training")
        #expect(version(false, true, false) == "not used for training")
        #expect(version(true, false, true) == "withdrawn")
        #expect(TrainingUsage(projects: 1, maxProjects: 100, bytes: 3_145_728, maxBytes: 2_147_483_648).text == "1 of 100 projects, 3 of 2048 MB")
    }
}
