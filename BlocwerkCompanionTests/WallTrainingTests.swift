import Foundation
import Testing
import UIKit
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

    @Test func anOverviewThatCannotBeReadSaysWhyAndNothingAboutTheAccount() async {
        let model = WallTrainingListModel(service: RefusingTrainingService())
        await model.load()
        #expect(model.overview == nil)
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
            TrainingVersion(id: UUID(), version: 1, confirmedAt: .now, approved: approved, rejected: rejected, withdrawn: withdrawn)
                .status(among: [])
        }
        #expect(version(false, false, false) == "waiting for an administrator")
        #expect(version(true, false, false) == "approved for training")
        #expect(version(false, true, false) == "not used for training")
        #expect(version(true, false, true) == "withdrawn")
        #expect(TrainingUsage(projects: 1, maxProjects: 100, bytes: 3_145_728, maxBytes: 2_147_483_648).text == "1 of 100 projects, 3 of 2048 MB")
    }

    @Test func aPickedPhotoIsUploadedAsAJPEGWithinThePixelLimit() async throws {
        let service = FakeWallTrainingService()
        let model = WallTrainingListModel(service: service)
        await model.load()
        let png = try #require(Self.photo(width: 400, height: 300))
        let id = await model.uploadPicked { png }
        #expect(id != nil && model.failure == nil && service.state.withLock { $0.uploads } == 1)
    }

    @Test func aSecondPickWhileTheFirstIsReadStartsNoSecondUpload() async throws {
        let service = FakeWallTrainingService()
        let model = WallTrainingListModel(service: service)
        await model.load()
        let png = try #require(Self.photo(width: 400, height: 300))
        let gate = AsyncGate()
        let first = Task {
            await model.uploadPicked {
                await gate.wait()
                return png
            }
        }
        await gate.requested()
        #expect(model.isUploading && !model.canUpload)
        #expect(await model.uploadPicked { png } == nil)
        gate.release()
        #expect(await first.value != nil)
        #expect(service.state.withLock { $0.uploads } == 1 && !model.isUploading)
    }

    @Test func aPhotoThatCannotBeReadSaysSoAndSendsNothing() async {
        let service = FakeWallTrainingService()
        let model = WallTrainingListModel(service: service)
        await model.load()
        #expect(await model.uploadPicked { nil } == nil)
        #expect(await model.uploadPicked { Data("not a photo".utf8) } == nil)
        #expect(model.failure == TrainingText.unreadablePhoto && service.state.withLock { $0.uploads } == 0)
    }

    @Test func aLargePhotoIsDownscaledOnThePhone() throws {
        let png = try #require(Self.photo(width: 400, height: 300))
        let jpeg = try #require(TrainingPhoto.jpeg(from: png, maxPixels: 30_000))
        let image = try #require(UIImage(data: jpeg)?.cgImage)
        #expect(image.width * image.height <= 30_000 && image.width == 200)
        #expect(TrainingPhoto.longestEdge(width: 8000, height: 6000, maxPixels: 24_000_000) == 5656)
        #expect(TrainingPhoto.longestEdge(width: 4032, height: 3024, maxPixels: 24_000_000) == 4032)
    }

    private static func photo(width: Int, height: Int) -> Data? {
        UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            return format
        }()).pngData { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }
}
