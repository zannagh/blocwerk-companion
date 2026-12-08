import Foundation

/// The runner card without a server: one own runner at work, one shared runner to approve and a waiting job.
extension StubWallAdminService {
    func runners(_ wallId: UUID) async throws -> WallRunners {
        if let known = runnerCards[wallId] {
            return known
        }
        let card = Self.sampleRunners(now: .now)
        runnerCards[wallId] = card
        return card
    }

    func setRunnerApproval(_ wallId: UUID, runnerId: UUID, approved: Bool) async throws {
        let card = try await runners(wallId)
        runnerCards[wallId] = WallRunners(
            enabled: card.enabled, canChangeRunners: card.canChangeRunners,
            runners: card.runners.map { runner in
                var changed = runner
                if runner.id == runnerId {
                    changed.approvedForThisWall = approved
                }
                return changed
            },
            jobs: card.jobs)
    }

    func revokeRunner(_ runnerId: UUID) async throws {
        for (wallId, card) in runnerCards {
            runnerCards[wallId] = WallRunners(
                enabled: card.enabled, canChangeRunners: card.canChangeRunners,
                runners: card.runners.filter { $0.id != runnerId }, jobs: card.jobs)
        }
    }

    func runnerWalls(_ runnerId: UUID) async throws -> [RunnerWallChoice] {
        [
            RunnerWallChoice(wallId: UUID(), name: "The Attic", serves: true),
            RunnerWallChoice(wallId: UUID(), name: "Garage board", serves: false),
        ]
    }

    func setRunnerServes(_ runnerId: UUID, wallId: UUID, serves: Bool) async throws -> [RunnerWallChoice] {
        try await runnerWalls(runnerId).map { $0.wallId == wallId ? RunnerWallChoice(wallId: wallId, name: $0.name, serves: serves) : $0 }
    }

    static func sampleRunners(now: Date) -> WallRunners {
        let own = RunnerInfo(
            id: UUID(), name: "Gaming PC", ownerName: "You", isMine: true, sharedWithOtherWalls: true, servesThisWall: true,
            isOnline: true, keyPrefix: "bwr_7f3a", lastSeenAt: now,
            capabilities: RunnerCapabilities(gpuName: "NVIDIA GeForce RTX 4070", vramMb: 12_288, maxQuality: "high", runnerVersion: "1.4.0", platform: "windows"),
            currentJob: RunnerCurrentJob(wallName: "The Attic", progress: 0.42, stage: "Training"), wallCount: 2)
        let shared = RunnerInfo(
            id: UUID(), name: "Mac Studio", ownerName: "Mara", isMine: false, sharedWithOtherWalls: true, servesThisWall: false,
            isOnline: false, keyPrefix: "bwr_c21d", lastSeenAt: now.addingTimeInterval(-3 * 3_600),
            capabilities: RunnerCapabilities(gpuName: "Apple M2 Max", vramMb: nil, maxQuality: "medium", runnerVersion: "1.4.0", platform: "macos"),
            wallCount: 3)
        let job = RunnerJob(
            id: UUID(), quality: "high", status: "Queued", progress: 0, stage: nil, attempts: 1,
            createdAt: now.addingTimeInterval(-25 * 60), runnerName: nil, kind: "splat")
        return WallRunners(enabled: true, canChangeRunners: true, runners: [own, shared], jobs: [job])
    }
}
