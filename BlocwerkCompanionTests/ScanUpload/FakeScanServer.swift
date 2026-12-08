import Foundation
import Synchronization
@testable import Blocwerk

/// The instance's scan routes in memory, behind `StubURLProtocol`: a begin answers the files it does not hold, a commit
/// with files missing is 409 with them. Canned answers for the begin or the commit go first.
final class FakeScanServer: Sendable {
    private struct State {
        var all: [String: Int64] = [:]
        var held: Set<String> = []
        /// Bytes of files arriving in chunks.
        var partial: [String: Int64] = [:]
        var received = false
        var packs = false
        var begins = 0
        var commits = 0
        var beginAnswers: [(Int, Data)] = []
        var commitAnswers: [(Int, Data, String?)] = []
    }

    private final class Box: Sendable {
        let state = Mutex(State())
    }

    private let box: Box
    let session: URLSession
    let base: URL

    /// `packs`: the instance takes packs of small files and says so in its state.
    init(package: ScanUploadPackage, holding: Set<String> = [], received: Bool = false, packs: Bool = false) {
        let box = Box()
        box.state.withLock {
            $0.all = package.files.mapValues(\.bytes)
            $0.held = holding
            $0.received = received
            $0.packs = packs
        }
        let scanId = package.scanId
        self.box = box
        (session, base) = StubURLProtocol.session { request in
            Self.answer(request, scanId: scanId, box: box)
        }
    }

    var begins: Int { box.state.withLock { $0.begins } }
    var commits: Int { box.state.withLock { $0.commits } }
    var held: Set<String> { box.state.withLock { $0.held } }

    /// Holds the first `bytes` of a file, as after a broken chunked upload.
    func hold(_ name: String, bytes: Int64) {
        box.state.withLock { $0.partial[name] = bytes }
    }

    /// Drops what arrived of a file, as the instance does after a wrong whole-file hash.
    func drop(_ name: String) {
        box.state.withLock { s in
            s.partial[name] = nil
            s.held.remove(name)
        }
    }

    /// Takes the chunk `start..<end` of `name`, as the instance does: only where its bytes end (409 otherwise).
    func chunk(_ name: String, start: Int64, end: Int64) -> (Int, Data) {
        box.state.withLock { s in
            let total = s.all[name] ?? 0
            let have = s.held.contains(name) ? total : s.partial[name] ?? 0
            if have == total, !s.held.contains(name) {
                // Every byte arrived before, unchecked: any chunk request checks and places it.
                s.held.insert(name)
                s.partial[name] = nil
                return (200, Self.progress(total, total))
            }
            if end <= have {
                return (200, Self.progress(total, have))
            }
            guard start == have else {
                return (409, Self.json(["message": "\(name): the server holds \(have) bytes; send the chunk that starts there."]))
            }
            s.partial[name] = end
            if end == total {
                s.held.insert(name)
                s.partial[name] = nil
            }
            return (200, Self.progress(total, end))
        }
    }

    private static func progress(_ total: Int64, _ have: Int64) -> Data {
        json(["bytes": total, "receivedBytes": have, "status": have >= total ? "received" : have > 0 ? "partial" : "missing"])
    }

    /// Like the instance's progress for a whole `.part` not placed yet.
    private static func unplaced(_ total: Int64) -> Data {
        json(["bytes": total, "receivedBytes": total, "status": "partial"])
    }

    /// What the file sender calls when a file arrives.
    func store(_ name: String) {
        _ = box.state.withLock { $0.held.insert(name) }
    }

    /// The instance has received the scan (as if with another manifest, when a begin is refused).
    func markReceived() {
        box.state.withLock { $0.received = true }
    }

    func answerBegin(_ status: Int, _ body: String) {
        box.state.withLock { $0.beginAnswers.append((status, Data(body.utf8))) }
    }

    /// The next commit answers this; `losing` drops a held file as it does (a file gone since the begin).
    func answerCommit(_ status: Int, _ body: String, losing: String? = nil) {
        box.state.withLock { $0.commitAnswers.append((status, Data(body.utf8), losing)) }
    }

    private static func answer(_ request: URLRequest, scanId: UUID, box: Box) -> (Int, Data) {
        let path = request.url?.path() ?? ""
        return box.state.withLock { s in
            if path.hasSuffix("/commit") {
                s.commits += 1
                if !s.commitAnswers.isEmpty {
                    let (status, body, losing) = s.commitAnswers.removeFirst()
                    if let losing {
                        s.held.remove(losing)
                    }
                    return (status, body)
                }
                let missing = s.all.keys.filter { !s.held.contains($0) }.sorted()
                guard missing.isEmpty else {
                    return (409, Self.json(["message": "Files are missing.", "problems": missing]))
                }
                s.received = true
            } else if request.httpMethod == "GET", let name = path.components(separatedBy: "/files/").last, path.contains("/files/") {
                let total = s.all[name] ?? 0
                if !s.held.contains(name), s.partial[name] == total {
                    return (200, Self.unplaced(total))
                }
                return (200, Self.progress(total, s.held.contains(name) ? total : s.partial[name] ?? 0))
            } else if request.httpMethod == "POST" {
                s.begins += 1
                if !s.beginAnswers.isEmpty {
                    return s.beginAnswers.removeFirst()
                }
            }
            return (200, Self.stateJSON(s, scanId: scanId))
        }
    }

    private static func stateJSON(_ s: State, scanId: UUID) -> Data {
        let missing = s.received ? [] : s.all.keys.filter { !s.held.contains($0) }.sorted()
        let total = s.all.values.reduce(0, +)
        let held = s.received ? total : s.held.reduce(0) { $0 + (s.all[$1] ?? 0) }
        return json([
            "scanId": scanId.uuidString, "wallId": ScanUploadKit.wall.uuidString,
            "status": s.received ? "received" : "uploading", "stage": NSNull(), "missing": missing,
            "totalFiles": s.all.count, "totalBytes": total, "receivedBytes": held,
        ].merging(s.packs ? ["maxPackBytes": 64 * 1024 * 1024] : [:]) { a, _ in a })
    }

    static func json(_ object: [String: Any]) -> Data {
        (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }
}
