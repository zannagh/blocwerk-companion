import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallRunnersTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let runnerId = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!

    nonisolated private static let cardJSON = """
    {"enabled":true,"canChangeRunners":true,"runners":[{"id":"7a000000-0000-4000-8000-000000000001","name":"Gaming PC",
    "ownerUserId":"7a000000-0000-4000-8000-0000000000aa","ownerName":"Mara","isMine":false,"sharedWithOtherWalls":true,
    "servesThisWall":false,"isOnline":false,"isRevoked":false,"keyPrefix":"bwr_ab12","createdAt":"2026-11-01T10:00:00+00:00",
    "lastSeenAt":"2026-12-08T07:00:00+00:00","lastJobAt":null,"capabilities":{"gpuName":"RTX 4070","vramMb":12288,
    "maxQuality":"high","memoryBudgetMb":null,"runnerVersion":"1.4.0","platform":"windows","capabilities":null,
    "texturesMemoryMb":null},"currentJob":{"jobId":"00000000-0000-0000-0000-000000000000","wallId":"00000000-0000-0000-0000-000000000000",
    "wallName":null,"progress":0,"stage":null,"otherWall":true},"wallCount":3,"approvedForThisWall":true,"isPaused":false}],
    "jobs":[{"id":"7a000000-0000-4000-8000-000000000009","captureId":"7a000000-0000-4000-8000-000000000008","quality":"high",
    "status":"Running","progress":0.42,"stage":"Training","attempts":2,"createdAt":"2026-12-08T09:00:00+00:00",
    "runnerName":"Gaming PC","kind":"splat"}]}
    """

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPWallAdminService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func decodesTheServersCard() throws {
        let card = try DocumentDecoder.decode(WallRunners.self, from: Data(Self.cardJSON.utf8))
        let runner = try #require(card.runners.first)
        #expect(runner.approvedForThisWall)
        #expect(runner.mayBeApproved)
        #expect(runner.currentJob?.otherWall == true)
        #expect(RunnerFormat.work(runner) == "Busy with another wall's job.")
        #expect(RunnerFormat.owner(runner) == "shared by Mara")
        #expect(RunnerFormat.capabilities(runner) == "RTX 4070 (12 GB) · up to high quality · windows · runner 1.4.0 · key bwr_ab12… · 3 wall(s)")
        let job = try #require(card.jobs.first)
        #expect(RunnerFormat.jobLabel(job) == "On runner \u{201C}Gaming PC\u{201D}: Training (42 %)")
    }

    @Test func theWebsSentences() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        #expect(RunnerFormat.ago(nil, now: now) == "never")
        #expect(RunnerFormat.ago(now.addingTimeInterval(-30), now: now) == "just now")
        #expect(RunnerFormat.ago(now.addingTimeInterval(-300), now: now) == "5 min ago")
        #expect(RunnerFormat.ago(now.addingTimeInterval(-5 * 3_600), now: now) == "5 h ago")
        #expect(RunnerFormat.ago(now.addingTimeInterval(-4 * 86_400), now: now) == "4 days ago")
        #expect(RunnerFormat.machine(RunnerCapabilities()) == "has not connected yet")
        let queued = RunnerJob(id: UUID(), quality: "high", status: "Queued", progress: 0, stage: nil, attempts: 3,
                               createdAt: now.addingTimeInterval(-120), runnerName: nil, kind: "textures")
        #expect(RunnerFormat.jobLabel(queued) == "Waiting: for a 3D runner")
        #expect(RunnerFormat.jobHint(queued, now: now) == "Wall textures · queued 2 min ago · claim 3")
    }

    @Test func theCallsUseTheDeviceRoutes() async throws {
        let (service, base) = service { request in
            switch (request.httpMethod, request.url?.path()) {
            case ("GET", "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/runners"): (200, Data(Self.cardJSON.utf8))
            case ("GET", "/api/v1/runners/7a000000-0000-4000-8000-000000000001/walls"),
                 ("PUT", "/api/v1/runners/7a000000-0000-4000-8000-000000000001/walls/5c97d764-de30-4729-876a-057113711c6a"):
                (200, Data(#"[{"wallId":"5c97d764-de30-4729-876a-057113711c6a","name":"Attic","serves":true}]"#.utf8))
            default: (204, Data())
            }
        }
        #expect(try await service.runners(wall).runners.count == 1)
        try await service.setRunnerApproval(wall, runnerId: runnerId, approved: false)
        try await service.revokeRunner(runnerId)
        #expect(try await service.runnerWalls(runnerId).first?.serves == true)
        _ = try await service.setRunnerServes(runnerId, wallId: wall, serves: true)
        let sent = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        #expect(sent.contains("PUT /api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/runners/7a000000-0000-4000-8000-000000000001/approval"))
        #expect(sent.contains("DELETE /api/v1/runners/7a000000-0000-4000-8000-000000000001"))
        #expect(!sent.contains { $0.hasPrefix("POST") }, "the app never creates a runner")
        let approval = try #require(StubURLProtocol.recorded(for: base).first { $0.url?.path().hasSuffix("/approval") == true })
        #expect(approval.httpBody == Data(#"{"value":false}"#.utf8))
    }

    @Test func theModelReloadsAfterAnApproval() async throws {
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        let model = WallRunnersModel(wallId: wall)
        await model.load(stub)
        let shared = try #require(model.card?.runners.first { $0.mayBeApproved })
        #expect(!shared.approvedForThisWall)
        await model.setApproval(stub, runner: shared, approved: true)
        #expect(model.card?.runners.first { $0.id == shared.id }?.approvedForThisWall == true)
        let own = try #require(model.card?.runners.first { $0.isMine })
        await model.revoke(stub, runner: own)
        #expect(model.card?.runners.contains { $0.id == own.id } == false)
    }

    @Test func approvingASharedRunnerNamesItAndItsOwner() throws {
        let card = try DocumentDecoder.decode(WallRunners.self, from: Data(Self.cardJSON.utf8))
        let runner = try #require(card.runners.first)
        #expect(RunnerFormat.approvalQuestion(runner) == "Let \u{201C}Gaming PC\u{201D} of Mara train this wall?")
    }
}
