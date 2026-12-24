import Foundation

extension DebugLaunch {
    /// `-bwDisputes YES`: the fixtures' list has disputed grades (with `-bwGradeVotes` for the boulder pages).
    static var disputesSample: [GradeDispute] {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwDisputes") else {
            return []
        }
        // Harder, easier, still the set grade, a variant of a family, and a circuit's two laps.
        let samples: [(id: String, lap: Int, grade: String?)] = [
            ("3684eda9-3d87-4a3d-aaae-45959a323298", 1, "6C"), ("f6cd3a34-4bf4-4fe2-995d-22723f444cf4", 1, "6B+"),
            ("868b524b-372c-4eb7-8e4a-f27dde59c7f9", 1, nil), ("ade2f129-95a9-49d6-b4a6-bdb8b3c9a1ee", 1, "7A+"),
            ("745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e", 2, "7A"),
            // A gym section's: harder, and still the set grade.
            ("6b1b0c2e-1111-4a6f-9c11-00000000f001", 1, "6A"), ("6b1b0c2e-1111-4a6f-9c11-00000000f004", 1, nil),
        ]
        return samples.compactMap { sample in
            UUID(uuidString: sample.id).map { GradeDispute(boulderId: $0, lap: sample.lap, grade: sample.grade) }
        }
        #else
        []
        #endif
    }
}
