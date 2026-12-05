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
    }

    private struct State {
        var scripts: [String: [Scripted]] = [:]
        var requests: [URLRequest] = []
        var running = 0
        var mostAtOnce = 0
        var finished: [String] = []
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
    /// The files whose running tasks a run waited for.
    var finished: [String] { state.withLock { $0.finished } }

    func finishRunning(scanId: UUID, file: String) async throws {
        state.withLock { $0.finished.append(file) }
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
            return s.scripts[file.name]?.isEmpty == false ? s.scripts[file.name]!.removeFirst() : nil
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
        case .status(let status, let body, let retryAfter):
            return ScanFileAnswer(status: status, body: Data(body.utf8), retryAfter: retryAfter)
        case nil:
            progress(file.bytes / 2)
            if let range = Self.range(request) {
                let (status, body) = server.chunk(String(file.name.split(separator: "@")[0]), start: range.start, end: range.end)
                return ScanFileAnswer(status: status, body: body, retryAfter: nil)
            }
            server.store(file.name)
            return ScanFileAnswer(status: 200, body: Data("{}".utf8), retryAfter: nil)
        }
    }

    /// `start..<end` from `Content-Range: bytes start-last/total`.
    static func range(_ request: URLRequest) -> (start: Int64, end: Int64)? {
        guard let header = request.value(forHTTPHeaderField: "Content-Range"), header.hasPrefix("bytes ") else {
            return nil
        }
        let parts = header.dropFirst(6).split(whereSeparator: { $0 == "-" || $0 == "/" }).compactMap { Int64($0) }
        return parts.count == 3 ? (parts[0], parts[1] + 1) : nil
    }
}
