import Foundation

/// Takes a scan's shape off the places it was linked to before. What cannot be removed stays listed for another try.
@MainActor
enum ScanLinkCleanup {
    /// Tries those on this instance; the answer is what is to say, nil when all went.
    static func run(scanId: UUID, library: HoldScanLibrary, source: ScanLinkSource) async -> String? {
        var said: String?
        for old in library.item(scanId)?.record.oldLinks ?? [] where old.instance == source.instance {
            do {
                let current = library.item(scanId)?.record.link
                if try await ScanLinkRemoval.remove(old, source: source, keeping: current) == .replaced {
                    said = ScanLinkText.replacedSince
                }
                library.forgetOldLink(old, of: scanId)
            } catch {
                said = "The old shape on \(old.productName) could not be removed. \(ScanLinkText.removal(error))"
            }
        }
        return said
    }
}
