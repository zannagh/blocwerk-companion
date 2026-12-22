import Foundation
import Testing
@testable import Blocwerk

/// Whose a saved scan is, in the list and in the upload sheet.
struct ScanAccessTests {
    private let alex = MarkReader(accountId: UUID(), keyTag: "alex")
    private let sam = MarkReader(accountId: UUID(), keyTag: "sam")

    private func package(_ owner: MarkReader?, on instance: String = "here") -> CapturePackage {
        CapturePackage(
            url: URL(filePath: "/scan"), byteCount: 1, scanId: UUID(), isComplete: true,
            owner: owner.map { ScanOwner($0, instance: instance) })
    }

    private func record(_ owner: MarkReader?, _ status: ScanUploadStatus = .uploading) -> ScanUploadRecord {
        var record = ScanUploadRecord(
            scanId: UUID(), folderName: "scan", wallId: UUID(), wallName: "The Attic", instance: "here", instanceHost: "x.test",
            allowsCellular: false, startedAt: .now, status: status)
        record.setOwner(owner ?? MarkReader())
        return record
    }

    private func whose(_ package: CapturePackage, _ record: ScanUploadRecord, _ reader: MarkReader) -> ScanAccess {
        .of(package, record: record, reader: reader, instance: "here")
    }

    private func whose(_ package: CapturePackage, _ reader: MarkReader) -> ScanAccess {
        .of(package, record: nil, reader: reader, instance: "here")
    }

    @Test func onlyItsPersonUsesARecordedScan() {
        #expect(whose(package(alex), alex) == .mine)
        #expect(whose(package(alex), sam) == .someoneElses)
        #expect(whose(package(alex), MarkReader()) == .signedOut)
        #expect(!ScanAccess.someoneElses.isUsable && !ScanAccess.signedOut.isUsable)
    }

    @Test func aScanWithoutAnOwnerIsUsedAsBefore() {
        #expect(whose(package(nil), sam) == .mine && whose(package(nil), MarkReader()) == .mine)
    }

    @Test func theUploadsOwnerCountsFirst() {
        #expect(whose(package(nil), record(alex), sam) == .someoneElses)
        #expect(whose(package(nil), record(alex, .received(at: .now)), sam) == .someoneElses)
        #expect(whose(package(sam), record(alex), alex) == .mine)
    }

    @Test func anOldUploadAsksAndAnOldReceivedOneDoesNot() {
        #expect(whose(package(nil), record(nil), sam) == .asks)
        #expect(whose(package(nil), record(nil, .received(at: .now)), sam) == .mine)
        #expect(whose(package(nil), record(MarkReader(keyTag: "earlier"), .received(at: .now)), sam) == .mine)
    }

    @Test func signedOutNoUnfinishedUploadSaysItGoesOn() {
        #expect(whose(package(nil), record(nil), MarkReader()) == .signedOut)
        #expect(whose(package(alex), record(alex), MarkReader()) == .signedOut)
        #expect(whose(package(nil), record(nil, .received(at: .now)), MarkReader()) == .mine)
    }

    /// The same person has another key and account on another instance.
    @Test func aScanOfAnotherInstanceIsNotJudged() {
        #expect(whose(package(alex, on: "elsewhere"), sam) == .mine)
    }

    @Test func theQuestionBeforeDeletingNamesNoWall() {
        let waiting = PackageListView.question(package(alex), record: record(alex))
        #expect(waiting == "It is not on the server yet. Deleted here, it is lost for the person who recorded it.")
        #expect(PackageListView.question(package(alex), record: record(alex, .received(at: .now))) == "The server has received it and keeps its copy.")
    }
}
