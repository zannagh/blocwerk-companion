import Foundation

/// The suggestions of the sample reader, kept while the app runs.
actor FixtureGymSuggestions {
    static let shared = FixtureGymSuggestions()

    private(set) var all = [
        GymSuggestion(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!, name: "Kletterwerk", address: "Ulm",
            relation: .climber, reason: "We climb there every week.", status: .declined,
            createdAt: Date.now.addingTimeInterval(-30 * 86_400), answer: "It is a rope gym without boulders."),
    ]

    func add(_ draft: GymSuggestionDraft) {
        all.insert(
            GymSuggestion(
                id: UUID(), name: draft.name, address: draft.address, relation: draft.relation, reason: draft.reason,
                status: .pending, createdAt: .now), at: 0)
    }

    func takeBack(_ id: UUID) {
        all = all.map { old in
            old.id != id ? old : GymSuggestion(
                id: old.id, name: old.name, address: old.address, relation: old.relation, reason: old.reason,
                status: .withdrawn, createdAt: old.createdAt)
        }
    }
}

extension FixtureGymService {
    func suggestions() async throws -> [GymSuggestion]? {
        await FixtureGymSuggestions.shared.all
    }

    func suggest(_ draft: GymSuggestionDraft) async throws {
        await FixtureGymSuggestions.shared.add(draft)
    }

    func takeBack(suggestion id: UUID) async throws {
        await FixtureGymSuggestions.shared.takeBack(id)
    }
}
