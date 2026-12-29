import Foundation

/// The merge and split routes of a training photo (`…/projects/{id}/holds`).
extension HTTPWallTrainingService {
    /// The contract version that added them.
    static let holdToolsSince = ContractVersion(major: 1, minor: 3)

    /// Nil unless the instance says it has them, so that an older one is offered nothing.
    func holdRoutes(_ projectId: UUID) async -> TrainingHoldRoutes? {
        guard let data = try? await send(ServerContractCheck.path, method: "GET"),
              let served = try? JSONDecoder().decode(ServedContract.self, from: data),
              served.current >= Self.holdToolsSince
        else {
            return nil
        }
        let holds = Self.projectPath(projectId, "/holds")
        return TrainingHoldRoutes(
            previewMerge: { first, second in
                try await post("\(holds)/merge/preview", HoldPairRequest(first: first, second: second))
            },
            merge: { kept, removed, stamp in
                let body = TrainingPairRequest(pair: HoldPairRequest(first: kept, second: removed), stamp: stamp)
                return try await post("\(holds)/merge", body)
            },
            previewSplit: { holdId, stroke in
                try await post("\(holds)/\(WallPaths.id(holdId))/split/preview", TrainingSplitRequest(stroke: stroke))
            },
            split: { holdId, stroke, stamp in
                try await post("\(holds)/\(WallPaths.id(holdId))/split", TrainingSplitRequest(stroke: stroke, stamp: stamp))
            },
            undo: { batchId in
                try await decode("\(holds)/tools/\(WallPaths.id(batchId))/undo", method: "POST")
            })
    }

    private func post<T: Decodable>(_ path: String, _ body: some Encodable) async throws -> T {
        try await decode(path, method: "POST", body: try JSONEncoder().encode(body))
    }
}
