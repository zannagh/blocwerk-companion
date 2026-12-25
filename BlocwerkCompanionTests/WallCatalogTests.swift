import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A wall's own boulder styles and hold types, as the device routes have them.
@MainActor
struct WallCatalogTests {
    private let wall = UUID()

    private func client(_ handler: @escaping StubURLProtocol.Handler) -> (APIClient, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session), base)
    }

    private func writes(_ base: URL) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod != "GET" }
    }

    private nonisolated static func list(_ names: [String], canAdd: Int = 10, hidden: Bool = false) -> Data {
        let entries = names.enumerated()
            .map { "{\"flag\":\(65536 << $0),\"name\":\"\($1)\",\"hidden\":\(hidden),\"own\":true}" }
        let builtIn = "{\"flag\":1,\"name\":\"Power\",\"hidden\":false,\"own\":false}"
        return Data("{\"entries\":[\(([builtIn] + entries).joined(separator: ","))],\"canAdd\":\(canAdd)}".utf8)
    }

    private func body(_ request: URLRequest) throws -> [String: String] {
        let object = try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any]
        return (object ?? [:]).mapValues { "\($0)" }
    }

    @Test func onlyWhatChangedIsSent() async throws {
        let (client, base) = client { _ in (200, Self.list(["Roof"])) }
        let service = HTTPWallCatalogService(client: client)
        let model = WallCatalogModel(wallId: wall, kind: .holdTypes)
        await model.load(from: service)
        #expect(model.own.map(\.name) == ["Roof"])
        #expect(await model.add("  Gaston ", with: service))
        #expect(await model.change(65536, WallCatalogChange(hidden: true), with: service))
        #expect(await model.change(65536, WallCatalogChange(name: "Arete"), with: service))
        let sent = writes(base)
        let root = "/api/v1/walls/\(WallPaths.id(wall))/hold-types"
        #expect(sent.map(\.httpMethod) == ["POST", "PUT", "PUT"])
        #expect(sent.map { $0.url?.path() } == [root, "\(root)/65536", "\(root)/65536"])
        #expect(try body(sent[0]) == ["name": "Gaston"])
        #expect(try body(sent[1]) == ["hidden": "1"])
        #expect(try body(sent[2]) == ["name": "Arete"])
    }

    @Test func aRefusalShowsItsSentenceAndRemakesTheField() async {
        let (client, base) = client { request in
            request.httpMethod == "GET"
                ? (200, Self.list(["Roof"])) : (400, Data("{\"message\":\"There is already a style called Power.\"}".utf8))
        }
        let service = HTTPWallCatalogService(client: client)
        let model = WallCatalogModel(wallId: wall, kind: .styles)
        await model.load(from: service)
        #expect(await !model.change(65536, WallCatalogChange(name: "Power"), with: service))
        #expect(model.failure == "There is already a style called Power.")
        #expect(model.revision == 1)
        #expect(model.own.map(\.name) == ["Roof"])
        // A clear refusal needs no second look.
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test(arguments: [("slab", ["Roof", "Slab"], true), ("slab", ["Roof"], false), ("roof", ["Roof"], false)])
    func aLostAddIsLookedUp(added: String, names: [String], isSaved: Bool) async {
        let reads = Mutex(0)
        let (client, base) = client { request in
            guard request.httpMethod == "GET" else {
                return (StubURLProtocol.noAnswer, Data())
            }
            return (200, Self.list(reads.withLock { $0 += 1; return $0 } == 1 ? ["Roof"] : names))
        }
        let service = HTTPWallCatalogService(client: client)
        let model = WallCatalogModel(wallId: wall, kind: .styles)
        await model.load(from: service)
        #expect(await model.add(added, with: service) == isSaved)
        #expect(model.failure == (isSaved ? nil : "The styles could not be changed. Try again."))
        #expect(model.own.map(\.name) == names)
        #expect(writes(base).count == 1)
    }

    @Test func aChangeThatArrivedWithoutItsAnswerIsNoFailure() async {
        let reads = Mutex(0)
        let (client, _) = client { request in
            guard request.httpMethod == "GET" else {
                return (502, Data())
            }
            return (200, Self.list(["Roof"], hidden: reads.withLock { $0 += 1; return $0 } > 1))
        }
        let service = HTTPWallCatalogService(client: client)
        let model = WallCatalogModel(wallId: wall, kind: .styles)
        await model.load(from: service)
        #expect(await model.change(65536, WallCatalogChange(hidden: true), with: service))
        #expect(model.failure == nil)
    }

    @Test(arguments: [403, 404])
    func whereItIsNotOfferedThereIsNoList(status: Int) async {
        let (client, _) = client { _ in (status, Data()) }
        let model = WallCatalogModel(wallId: wall, kind: .styles)
        await model.load(from: HTTPWallCatalogService(client: client))
        #expect(model.catalog == nil)
    }

    /// The answer waits until the second call was turned away: else the first may be over before the second begins, and both
    /// are right to run.
    @Test func nothingElseStartsWhileOneRuns() async {
        let answer = DispatchSemaphore(value: 0)
        let (client, base) = client { _ in
            _ = answer.wait(timeout: .now() + 10)
            return (200, Self.list(["Roof"], canAdd: 0))
        }
        let service = HTTPWallCatalogService(client: client)
        let model = WallCatalogModel(wallId: wall, kind: .styles)
        let first = Task { await model.add("Slab", with: service) }
        while !model.isBusy {
            await Task.yield()
        }
        #expect(await !model.add("Comp", with: service))
        answer.signal()
        #expect(await first.value)
        #expect(writes(base).count == 1)
        #expect(model.catalog?.canAdd == 0)
    }

    @Test func aNameWaitsForTheRunningCallAndNothingElseDoes() async throws {
        let (client, base) = client { request in
            switch request.httpMethod {
            case "POST":
                Thread.sleep(forTimeInterval: 0.3)
                return (400, Data("{\"message\":\"There is already a style called Power.\"}".utf8))
            case "PUT":
                return (200, Self.list(["Arete"]))
            default:
                return (200, Self.list(["Roof"]))
            }
        }
        let service = HTTPWallCatalogService(client: client)
        let model = WallCatalogModel(wallId: wall, kind: .styles)
        await model.load(from: service)
        let adding = Task { await model.add("Power", with: service) }
        while !model.isBusy {
            await Task.yield()
        }
        #expect(await !model.change(65536, WallCatalogChange(hidden: true), with: service))
        #expect(await !model.add("Comp", with: service))
        #expect(await model.change(65536, WallCatalogChange(name: "Arete"), with: service))
        #expect(await !adding.value)
        #expect(writes(base).map(\.httpMethod) == ["POST", "PUT"])
        #expect(try body(writes(base)[1]) == ["name": "Arete"])
        #expect(model.failure == "There is already a style called Power.")
        // The field left while Hide takes its name along: not sent a second time.
        let hiding = Task { await model.change(65536, WallCatalogChange(name: "Arete", hidden: false), with: service) }
        while !model.isBusy {
            await Task.yield()
        }
        #expect(await !model.change(65536, WallCatalogChange(name: "Arete"), with: service))
        _ = await hiding.value
        #expect(writes(base).count == 3)
    }

    @Test(arguments: [
        ((0, 0, 0, 0), "Every hold has a colour already."),
        ((5, 0, 0, 5), "No colour could be suggested: the photos were not clear enough."),
        ((24, 17, 1, 6), "18 of 24 holds without a colour got a suggested one. For 6 the photo was not clear enough."),
        ((1, 0, 1, 0), "1 of 1 hold without a colour got a suggested one."),
        ((3, 2, 0, 1), "2 of 3 holds without a colour got a suggested one. For 1 the photo was not clear enough."),
    ])
    func theColoursFoundInWords(counts: (Int, Int, Int, Int), words: String) {
        let found = HoldColorSuggestion(considered: counts.0, proposed: counts.1, fromLinked: counts.2, leftUnset: counts.3)
        #expect(found.summary == words)
    }

    @Test func coloursAreAskedForOnceAndWaitedFor() async {
        let answer = DispatchSemaphore(value: 0)
        let (client, base) = client { _ in
            _ = answer.wait(timeout: .now() + 10)
            return (200, Data("{\"considered\":2,\"proposed\":2,\"fromLinked\":0,\"leftUnset\":0,\"changedMeanwhile\":0}".utf8))
        }
        let service = HTTPWallAdminService(client: client)
        let model = HoldColorsModel(wallId: wall)
        let first = Task { await model.find(with: service) }
        while !model.isBusy {
            await Task.yield()
        }
        #expect(await !model.find(with: service))
        answer.signal()
        #expect(await first.value)
        #expect(model.done == "2 of 2 holds without a colour got a suggested one.")
        let sent = writes(base)
        #expect(sent.map { $0.url?.path() } == ["/api/walls/\(WallPaths.id(wall))/holds/suggest-colors"])
        #expect(sent.first?.timeoutInterval == 300)
    }

    @Test(arguments: [
        (409, "{\"message\":\"A run is in progress.\"}", "A run is in progress."),
        (500, "", "Could not find hold colours. Try again."),
        (404, "", "Could not find hold colours. Try again."),
    ])
    func coloursThatFailSayWhy(status: Int, answer: String, words: String) async {
        let (client, _) = client { _ in (status, Data(answer.utf8)) }
        let model = HoldColorsModel(wallId: wall)
        #expect(await model.find(with: HTTPWallAdminService(client: client)))
        #expect(model.failure == words)
        #expect(model.done == nil)
    }
}
