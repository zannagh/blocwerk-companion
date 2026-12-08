import Foundation
import Synchronization
@testable import Blocwerk

/// Stores each file on the fake instance, unless a scripted answer for its name comes first: a status, or a thrown
/// `URLError` for no connection. Records every request and the most files it was sending at once.
final class FakeScanFileSender: ScanFileSending {
    enum Scripted: Sendable {
        case status(Int, String = "{}", retryAfter: Int? = nil)
        case noConnection
        case error(URLError)
        /// 422 for a wrong whole-file hash: the instance drops the file.
        case wrongWholeHash
        /// A pack taken whole, answered with a body this app cannot read.
        case unreadablePackAnswer
        /// 409 for a chunk while the instance holds `holding` bytes of the file (another task sent them).
        case conflict(holding: Int64)
    }

    private struct State {
        var scripts: [String: [Scripted]] = [:]
        var requests: [URLRequest] = []
        var running = 0
        var mostAtOnce = 0
        var finished: [String] = []
        var packs: [[String]] = []
        var prefixScripts: [String: Scripted] = [:]
    }

    private let state = Mutex(State())
    private let server: FakeScanServer
    private let pause: Duration

    init(server: FakeScanServer, pause: Duration = .zero) {
        self.server = server
        self.pause = pause
    }

    var requests: [URLRequest] { state.withLock { $0.requests } }
    var sentNames: [String] { requests.compactMap { $0.url?.path().components(separatedBy: "/files/").last } }
    var mostAtOnce: Int { state.withLock { $0.mostAtOnce } }
    /// The files of each pack sent, in order.
    var packs: [[String]] { state.withLock { $0.packs } }

    /// The files whose running tasks a run waited for.
    var finished: [String] { state.withLock { $0.finished } }

    func finishRunning(scanId: UUID, file: String, progress: @escaping @Sendable (Int64) -> Void) async throws -> Bool {
        state.withLock { $0.finished.append(file) }
        return false
    }

    /// Every request whose body name starts with `prefix` gets `answer`.
    func scriptAll(prefix: String, _ answer: Scripted) {
        state.withLock { $0.prefixScripts[prefix] = answer }
    }

    func script(_ name: String, _ answers: Scripted...) {
        state.withLock { $0.scripts[name, default: []].append(contentsOf: answers) }
    }

    func send(
        _ request: URLRequest, file: ScanUploadFile, progress: @escaping @Sendable (Int64) -> Void
    ) async throws -> ScanFileAnswer {
        let scripted = state.withLock { s -> Scripted? in
            s.requests.append(request)
            s.running += 1
            s.mostAtOnce = max(s.mostAtOnce, s.running)
            if s.scripts[file.name]?.isEmpty == false {
                return s.scripts[file.name]!.removeFirst()
            }
            return s.prefixScripts.first { file.name.hasPrefix($0.key) }?.value
        }
        defer { state.withLock { $0.running -= 1 } }
        if pause > .zero {
            try await Task.sleep(for: pause)
        }
        switch scripted {
        case .noConnection:
            throw URLError(.notConnectedToInternet)
        case .error(let error):
            throw error
        case .wrongWholeHash:
            server.drop(String(file.name.split(separator: "@")[0]))
            return ScanFileAnswer(status: 422, body: Data(#"{"message":"wrong hash"}"#.utf8), retryAfter: nil)
        case .unreadablePackAnswer:
            let names = try Self.packNames(file.url)
            names.forEach(server.store)
            state.withLock { $0.packs.append(names) }
            return ScanFileAnswer(status: 200, body: Data("<html>OK</html>".utf8), retryAfter: nil)
        case .conflict(let holding):
            server.hold(String(file.name.split(separator: "@")[0]), bytes: holding)
            return ScanFileAnswer(status: 409, body: Data(#"{"message":"other bytes"}"#.utf8), retryAfter: nil)
        case .status(let status, let body, let retryAfter):
            return ScanFileAnswer(status: status, body: Data(body.utf8), retryAfter: retryAfter)
        case nil:
            progress(file.bytes / 2)
            if request.url?.path().hasSuffix("/packs") == true {
                let names = try Self.packNames(file.url)
                names.forEach(server.store)
                state.withLock { $0.packs.append(names) }
                return ScanFileAnswer(status: 200, body: FakeScanServer.json(["scanId": "x", "received": names]), retryAfter: nil)
            }
            if let range = ScanChunkChainer.range(request) {
                let (status, body) = server.chunk(String(file.name.split(separator: "@")[0]), start: range.start, end: range.end)
                return ScanFileAnswer(status: status, body: body, retryAfter: nil)
            }
            server.store(file.name)
            return ScanFileAnswer(status: 200, body: Data("{}".utf8), retryAfter: nil)
        }
    }

    /// The names in a pack's index, read as the instance reads them.
    static func packNames(_ url: URL) throws -> [String] {
        let data = try Data(contentsOf: url)
        let length = Int(data[0..<8].reduce(UInt64(0)) { $0 << 8 | UInt64($1) })
        let index = try JSONSerialization.jsonObject(with: data[8..<(8 + length)]) as? [[String: Any]] ?? []
        return index.compactMap { $0["name"] as? String }
    }
}
