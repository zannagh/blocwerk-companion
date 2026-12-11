import Foundation
import Testing
@testable import Blocwerk

/// The scan list's new fields, and which button each state gets.
struct ScanStateTests {
    private let id = "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10"

    private func scan(_ extra: String) throws -> WallScanSummary {
        let json = #"{"scanId":"\#(id)","createdAt":"2026-11-28T07:00:00Z","receivedAt":"2026-11-28T07:10:00Z","stage":null,"deviceModel":"iPhone 17 Pro","totalBytes":1048576,"synthetic":false\#(extra)}"#
        return try DocumentDecoder.decode(WallScanSummary.self, from: Data(json.utf8))
    }

    @Test func anOlderServersListStillReadsAndOffersNothing() throws {
        let old = try scan("")
        #expect(old.status == nil && old.rawRemovedAt == nil && old.processTitle == nil && old.retentionNote == nil)
        #expect(old.line.hasSuffix(": Uploading"))
        let page = #"{"mode":"Scan","canSwitchToPanels":true,"scans":[],"mayDeleteScans":false}"#
        #expect(try DocumentDecoder.decode(WallScanSettings.self, from: Data(page.utf8)).scans.isEmpty)
    }

    @Test func theNewFieldsDecode_byNumberOrName() throws {
        let failed = try scan(#","status":16,"deletesAt":"2026-12-12T00:00:00Z","deletesScan":true,"rawRemoving":false"#)
        #expect(failed.status == .failed && failed.deletesScan == true && failed.rawRemoving == false)
        #expect(failed.retentionNote?.hasPrefix("deleted on ") == true && failed.retentionNote?.hasSuffix(" unless processed") == true)
        #expect(failed.line.hasSuffix(": Processing failed"))
        #expect(try scan(#","status":"ProcessingQueued""#).status == .queued)
        #expect(try scan(#","status":3"#).status == .uploading)
        let removed = try scan(#","status":15,"rawRemovedAt":"2026-12-01T00:00:00Z""#)
        #expect(removed.retentionNote?.hasPrefix("raw files deleted on ") == true)
    }

    @Test func theButtonFollowsTheWeb() throws {
        #expect(try scan(#","status":11"#).processTitle == "Process this scan")
        #expect(try scan(#","status":16"#).processTitle == "Retry")
        #expect(try scan(#","status":15,"rawRemovedAt":"2026-12-01T00:00:00Z""#).processTitle == "Process again")
        #expect(try scan(#","status":11,"rawRemovedAt":"2026-12-01T00:00:00Z""#).processTitle == nil)
        #expect(try scan(#","status":16,"rawRemoving":true"#).processTitle == nil)
        for busy in [0, 12, 13, 14] {
            #expect(try scan(#","status":\#(busy)"#).processTitle == nil)
        }
        #expect(ScanState.allCases.filter(\.isBusy) == [.queued, .processing, .importing])
    }

    @Test func aRefusalListsItsProblems() {
        let body = Data(#"{"message":"This scan cannot be processed.","problems":["No 3D model.","Another update is open."]}"#.utf8)
        #expect(AdminRefusalText.read(from: body) == "This scan cannot be processed.\n• No 3D model.\n• Another update is open.")
        #expect(AdminRefusalText.read(from: Data(#"{"message":"No.","problems":[]}"#.utf8)) == "No.")
        #expect(AdminRefusalText.read(from: Data()) == nil)
    }

    @Test func aPhotoIsTickedWhenTheManifestGivesItAPanel() {
        let known = ScanProcessPhoto(ScanPanelPhoto(file: "a.jpg", col: -1, row: 2))
        #expect(known.use && known.sent == ScanPanelPhoto(file: "a.jpg", col: -1, row: 2))
        let unknown = ScanProcessPhoto(ScanPanelPhoto(file: "b.jpg", col: nil, row: nil))
        #expect(!unknown.use && unknown.col == 0 && unknown.row == 0)
    }
}
