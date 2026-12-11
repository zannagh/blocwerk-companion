import Foundation
import Synchronization
@testable import Blocwerk

/// A run on the stub server: its status and flags, what Apply answers, and every path asked for.
final class ApplyStubServer: Sendable {
    let status = Mutex(4)
    let check3D = Mutex(false)
    let version = Mutex("v-41")
    let applies = Mutex<[(Int, String)]>([])
    let paths = Mutex<[String]>([])
    /// Every read fails (503) while set, as when the instance is unreachable.
    let down = Mutex(false)
    /// An accepted Apply is done at once; while false it stays queued (the run keeps waiting for its review).
    let picksUp = Mutex(true)

    func handle(_ request: URLRequest) -> (Int, Data) {
        let path = request.url?.path() ?? ""
        paths.withLock { $0.append("\(request.httpMethod ?? "GET") \(path)") }
        if path.hasSuffix("/apply") {
            let (code, body) = applies.withLock { $0.isEmpty ? (202, "{}") : $0.removeFirst() }
            if code == 202, picksUp.withLock({ $0 }) {
                status.withLock { $0 = UpdateRunState.done }
            }
            return (code, Data(body.utf8))
        }
        if down.withLock({ $0 }) {
            return (503, Data())
        }
        if path.hasSuffix("/recheck") {
            check3D.withLock { $0 = false }
            return (202, Data(#"{"pending":true}"#.utf8))
        }
        if path.hasSuffix("/summary") {
            let v = version.withLock { $0 }
            return (200, Data(#"{"refreshId":"\#(UpdateReviewFixture.runId)","status":\#(status.withLock { $0 }),"canApply":true,"decisionsVersion":"\#(v)","summary":{"refound":3}}"#.utf8))
        }
        let run = #"{"id":"\#(UpdateReviewFixture.runId)","status":\#(status.withLock { $0 }),"check3DPending":\#(check3D.withLock { $0 }),"lookOver":{"pendingSince":"2026-12-10T10:00:00Z","openFindings":2}}"#
        return (200, Data(run.utf8))
    }
}
