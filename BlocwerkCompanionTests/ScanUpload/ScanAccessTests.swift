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
            owner: owner.map { ScanOwner($0, instance: instance, host: "\(instance).test") })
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

    /// The same person has another key and account on another instance, so nobody can be recognised there.
    @Test func aScanOfAnotherInstanceIsOnlyUsedThere() {
        let there = ScanAccess.elsewhere(host: "there.test")
        for reader in [sam, alex, MarkReader()] {
            #expect(whose(package(alex, on: "there"), reader) == there)
            for status in [ScanUploadStatus.uploading, .stopped(message: "Paused."), .received(at: .now)] {
                var upload = record(alex, status)
                (upload.instance, upload.instanceHost) = ("there", "there.test")
                #expect(whose(package(alex, on: "there"), upload, reader) == there)
            }
        }
        #expect(!there.isUsable && there.text?.text == "Recorded on there.test")
        let back = ScanAccess.of(package(alex, on: "there"), record: nil, reader: alex, instance: "there")
        #expect(back == .mine)
    }

    @Test func theQuestionBeforeDeletingNamesTheScanButNoWall() {
        var scan = package(alex)
        scan.startedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let name = "The scan of \(Date(timeIntervalSince1970: 1_800_000_000).formatted(.dateTime))"
        let waiting = PackageListView.question(scan, record: record(alex))
        #expect(waiting == "\(name) is not on the server yet. Deleted here, it is lost for the person who recorded it.")
        #expect(PackageListView.question(scan, record: record(alex, .received(at: .now))) == "\(name) is on the server, which keeps its copy.")
    }
}
