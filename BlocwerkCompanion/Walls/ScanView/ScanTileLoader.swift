import UIKit

/// The tiles of one panel's scan zoom on their way to the screen. A tile shows as soon as it has loaded; the tiles of
/// an earlier plan stay under it until every tile of the new one has loaded or failed, and then go, with their images.
/// Decoded tiles are capped by bytes (a 1536 px tile is about 9 MB): past the cap, the least recently wanted ones off
/// the plan go first, so a long pan whose plan never completes cannot pile them up; tiles still drawn are never
/// dropped. Loads the plan no longer needs are cancelled; a failed tile is tried again after `retryAfter`, also while
/// the view sits still.
@MainActor
@Observable
final class ScanTileLoader {
    private(set) var images: [String: UIImage] = [:]
    private(set) var kept: [ScanTile] = []
    private var plan: [ScanTile] = []
    private var failedAt: [String: Date] = [:]
    private var loads: [String: Task<Void, Never>] = [:]
    private var retries: [String: Task<Void, Never>] = [:]
    private var used: [String: Int] = [:]
    private var tick = 0
    private let fetch: @Sendable (String) async -> Data?
    private let capBytes: Int
    private let retryAfter: TimeInterval
    private let now: () -> Date

    init(
        capBytes: Int = 96 * 1024 * 1024, retryAfter: TimeInterval = 15, now: @escaping () -> Date = Date.init,
        fetch: @escaping @Sendable (String) async -> Data?
    ) {
        self.capBytes = capBytes
        self.retryAfter = retryAfter
        self.now = now
        self.fetch = fetch
    }

    /// What to draw, coarse levels first: the kept tiles and the loaded ones of the plan.
    var drawn: [ScanTile] {
        let wanted = Set(plan)
        let shown = kept.filter { !wanted.contains($0) } + plan
        return shown.filter { images[$0.sha] != nil }.sorted { $0.level < $1.level }
    }

    func want(_ tiles: [ScanTile]) {
        plan = tiles
        tick += 1
        let shas = Set(tiles.map(\.sha))
        for (sha, task) in loads where !shas.contains(sha) {
            task.cancel()
            loads[sha] = nil
        }
        for sha in shas {
            used[sha] = tick
            if images[sha] == nil, loads[sha] == nil, !hasFailedLately(sha) {
                loads[sha] = Task { await load(sha) }
            }
        }
        settle()
    }

    /// Stops every load and drops every tile (the view went away, or the scan no longer shows).
    func clear() {
        loads.values.forEach { $0.cancel() }
        loads = [:]
        retries.values.forEach { $0.cancel() }
        retries = [:]
        plan = []
        kept = []
        images = [:]
        used = [:]
    }

    /// Waits for the loads of these tiles, if under way (tests).
    func idle(_ shas: [String]) async {
        for sha in shas {
            await loads[sha]?.value
        }
    }

    private func hasFailedLately(_ sha: String) -> Bool {
        failedAt[sha].map { now().timeIntervalSince($0) < retryAfter } ?? false
    }

    private func load(_ sha: String) async {
        let data = await fetch(sha)
        let image = await data.flatMap(UIImage.init(data:))?.byPreparingForDisplay()
        guard !Task.isCancelled else {
            return
        }
        loads[sha] = nil
        if let image {
            images[sha] = image
            failedAt[sha] = nil
            trim()
        } else {
            failedAt[sha] = now()
            scheduleRetry(sha)
        }
        settle()
    }

    /// One more try after `retryAfter`, if the plan still wants the tile then.
    private func scheduleRetry(_ sha: String) {
        retries[sha]?.cancel()
        let delay = retryAfter
        retries[sha] = Task {
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else {
                return
            }
            retries[sha] = nil
            if plan.contains(where: { $0.sha == sha }), images[sha] == nil, loads[sha] == nil {
                failedAt[sha] = nil
                loads[sha] = Task { await load(sha) }
            }
        }
    }

    /// Past the cap, drops the least recently wanted images neither the plan nor the drawn tiles need.
    private func trim() {
        let wanted = Set(plan.map(\.sha) + kept.map(\.sha))
        var total = images.values.reduce(0) { $0 + Self.bytes(of: $1) }
        for sha in images.keys.filter({ !wanted.contains($0) }).sorted(by: { used[$0, default: 0] < used[$1, default: 0] }) {
            guard total > capBytes, let image = images[sha] else {
                break
            }
            total -= Self.bytes(of: image)
            images[sha] = nil
        }
    }

    /// Once the plan is complete, drops every tile and image outside it.
    private func settle() {
        guard plan.allSatisfy({ images[$0.sha] != nil || failedAt[$0.sha] != nil }) else {
            return
        }
        kept = plan
        let shas = Set(plan.map(\.sha))
        images = images.filter { shas.contains($0.key) }
    }

    static func bytes(of image: UIImage) -> Int {
        Int(image.size.width * image.scale * image.size.height * image.scale * 4)
    }
}
