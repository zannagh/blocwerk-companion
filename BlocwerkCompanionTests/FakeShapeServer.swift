import CryptoKit
import Foundation
import Synchronization
@testable import Blocwerk

/// The app API 1.27.0 as far as linking a scan needs it: two walls, one product with a set, and its shapes.
final class FakeShapeServer: Sendable {
    static let wall = "5b000000-0000-4000-8000-000000000001"
    static let product = "7e000000-0000-4000-8000-000000000001"
    static let member = "9c000000-0000-4000-8000-000000000003"
    /// A product that can be merged into `product`.
    static let other = "7e000000-0000-4000-8000-0000000000aa"

    /// `other` has become `product`: every route answers for the latter.
    let isMerged = Mutex(false)
    /// The reader can no longer see the wall: its routes are gone, the shared product stays.
    let isWallGone = Mutex(false)

    /// What the wall shows, by hold of the set.
    let shapes = Mutex<[String: String]>([:])
    /// What was asked to change, in order.
    let changes = Mutex<[String]>([])
    let bodies = Mutex<[Data]>([])
    /// Set to refuse the next sends.
    let refusal = Mutex<(Int, String)?>(nil)

    func client() -> APIClient {
        let (session, base) = StubURLProtocol.session { self.handle($0) }
        return APIClient(baseURL: base, session: session)
    }

    private func handle(_ request: URLRequest) -> (Int, Data) {
        let path = request.url?.path() ?? ""
        let method = request.httpMethod ?? "GET"
        if path == "/api/v1/me/walls" {
            return (200, Data("""
                [{"id":"\(Self.wall)","name":"The Attic","memberCount":2,"hasPhoto":false,"role":"Moderator"},
                 {"id":"5b000000-0000-4000-8000-000000000002","name":"Gym","memberCount":9,"hasPhoto":false,"role":"Member"}]
                """.utf8))
        }
        if path.hasSuffix("/model") {
            let member = String((request.url?.query() ?? "").dropFirst("setMember=".count))
            changes.withLock { $0.append("\(method) \(member)") }
            if let refused = refusal.withLock({ $0 }) {
                return (refused.0, Data(refused.1.utf8))
            }
            if isWallGone.withLock({ $0 }) {
                return (404, Data())
            }
            if method == "DELETE" {
                let wanted = request.value(forHTTPHeaderField: "If-Match")
                if let wanted, shapes.withLock({ $0[member].map { "\"\($0)\"" } }) != wanted {
                    return (409, Data(#"{"message":"The shape has changed."}"#.utf8))
                }
                shapes.withLock { $0[member] = nil }
                return (204, Data())
            }
            let body = Self.body(of: request)
            bodies.withLock { $0.append(body) }
            // As the real one: the same file gives the same shape.
            shapes.withLock { $0[member] = SHA256.hash(data: body).map { String(format: "%02x", $0) }.joined() }
            return (200, answer())
        }
        return read(path)
    }

    private func read(_ path: String) -> (Int, Data) {
        let id = String(path.split(separator: "/").last ?? "")
        guard path.contains("hold-products/"), id == Self.product || id == Self.other else {
            return (404, Data())
        }
        if path.hasPrefix("/api/v1/hold-products/") {
            return (200, answer(id: id, showsShapes: false))
        }
        if isWallGone.withLock({ $0 }) {
            return (404, Data())
        }
        return (200, answer(id: isMerged.withLock { $0 } ? Self.product : id))
    }

    private func answer(id: String = FakeShapeServer.product, showsShapes: Bool = true) -> Data {
        let models = shapes.withLock { showsShapes ? $0 : [:] }.map { member, sha in
            let place = member.isEmpty ? "null" : "\"\(member)\""
            return #"{"setMember":\#(place),"url":"/m","sha256":"\#(sha)","bytes":1,"ownOfThisWall":true}"#
        }
        return Data("""
            {"id":"\(id)","manufacturerId":"7d000000-0000-4000-8000-000000000001","manufacturer":"Kieselform",
             "name":"Technical Crimp","buyUrl":null,"imageSha":null,"approval":"Approved",
             "set":[{"id":"9c000000-0000-4000-8000-000000000001","name":"1/4"},{"id":"\(Self.member)","name":"3/4"}],
             "models":[\(models.joined(separator: ","))]}
            """.utf8)
    }

    /// A stubbed request carries its body as a stream.
    private static func body(of request: URLRequest) -> Data {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else {
            return Data()
        }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: buffer.count)
            if read <= 0 {
                break
            }
            data.append(contentsOf: buffer[0..<read])
        }
        return data
    }
}
