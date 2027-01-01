import Foundation
import Observation

/// Linking one scan: the wall, then the product, then which hold of its set.
@MainActor
@Observable
final class ScanLinkModel {
    let source: ScanLinkSource
    private let scanId: UUID
    private let library: HoldScanLibrary

    /// Nil until the walls are read.
    private(set) var walls: [MeWall]?
    private(set) var wall: MeWall?
    private(set) var wallProducts: [HoldsDocumentProduct]?
    /// The chosen product as the wall shows it, with its set and shapes.
    private(set) var picked: HoldProduct?
    var memberId: UUID?
    private(set) var failure: String?
    private(set) var isSending = false
    private(set) var isDone = false
    /// Called once the scan is linked, with what is left to say: the pages close. (A page under another one hears
    /// nothing of a changed value, so it is not watched.)
    @ObservationIgnored var done: (String?) -> Void = { _ in }

    init(scanId: UUID, library: HoldScanLibrary, source: ScanLinkSource) {
        self.scanId = scanId
        self.library = library
        self.source = source
    }

    /// The scan's model, to look at before it is sent.
    var shapeFile: URL? {
        library.item(scanId)?.folder.model
    }

    /// The wall's products, with the chosen one first when the search found it elsewhere.
    var shownProducts: [HoldsDocumentProduct] {
        let products = wallProducts ?? []
        guard let picked, !products.contains(where: { $0.id == picked.id }) else {
            return products
        }
        return [picked.pictured] + products
    }

    var member: HoldProductSetHold? {
        picked?.set?.first { $0.id == memberId }
    }

    var canLink: Bool {
        guard let picked, !isSending else {
            return false
        }
        return picked.set?.isEmpty != false || member != nil
    }

    /// The wall has a shape of its own for this hold already.
    var replaces: Bool {
        picked?.models?.contains { $0.setMember == member?.id && $0.ownOfThisWall } == true
    }

    func load() async {
        guard walls == nil else {
            return
        }
        failure = nil
        do {
            let read = try await source.walls()
            walls = read
            let linked = library.item(scanId)?.record.link?.wallId
            if let first = read.first(where: { $0.id == linked }) ?? read.first {
                await choose(first)
            }
        } catch is CancellationError {
            return
        } catch {
            failure = ScanLinkText.message(for: error)
        }
    }

    func choose(_ next: MeWall) async {
        (wall, wallProducts, picked, memberId, failure) = (next, nil, nil, nil, nil)
        do {
            let products = try await source.wallProducts(next.id)
            if wall == next {
                wallProducts = products.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            }
        } catch is CancellationError {
            return
        } catch {
            if wall == next {
                // The search still works without the list.
                wallProducts = []
                failure = ScanLinkText.message(for: error)
            }
        }
    }

    func pick(_ productId: UUID) async {
        guard let wall, !isSending else {
            return
        }
        failure = nil
        do {
            let product = try await source.search(wall.id).product(productId)
            if self.wall == wall {
                (picked, memberId) = (product, nil)
            }
        } catch is CancellationError {
            return
        } catch {
            failure = ScanLinkText.message(for: error)
        }
    }

    func send() async {
        guard canLink, let wall, let picked, let item = library.item(scanId) else {
            return
        }
        isSending = true
        failure = nil
        defer { isSending = false }
        var link = HoldScanLink(
            instance: source.instance, host: source.host, wallId: wall.id, wallName: wall.name, productId: picked.id,
            productName: picked.name, setMemberId: member?.id, setMemberName: member?.name)
        do {
            let glb = try await Self.shape(of: item.folder.model)
            let answer = try await source.send(glb, link)
            link.sha256 = answer.models?.first { $0.setMember == link.setMemberId && $0.ownOfThisWall }?.sha256
        } catch {
            failure = ScanLinkText.message(for: error)
            return
        }
        let old = library.item(scanId)?.record.link
        library.setLink(link, of: scanId)
        var leftOver: String?
        if let old, old.instance == link.instance, !old.isSamePlace(as: link) {
            leftOver = await removeOld(old)
        }
        isDone = true
        done(leftOver)
    }

    /// Linked elsewhere before: that shape goes, so a wrong link does not stay behind.
    private func removeOld(_ old: HoldScanLink) async -> String? {
        do {
            let outcome = try await ScanLinkRemoval.remove(old, source: source)
            return outcome == .replaced ? ScanLinkText.replacedSince : nil
        } catch {
            return "The old shape on \(old.productName) could not be removed. \(ScanLinkText.message(for: error))"
        }
    }

    /// The scan's model as the server takes it, made off the main thread.
    private static func shape(of model: URL) async throws -> Data {
        let glb = try await Task.detached(priority: .userInitiated) {
            try GLBWriter.data(for: HoldModelFile.read(model), pictureSide: 1024)
        }.value
        guard glb.count <= ScanLinkText.mostBytes else {
            throw APIError.rejected(message: ScanLinkText.tooLarge)
        }
        return glb
    }
}
