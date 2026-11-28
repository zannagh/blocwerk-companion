import Foundation

/// A training session that was logged but not saved, kept on this iPhone per instance so a refused or interrupted
/// save (a 401 signs the app out) does not lose the sets. The screen offers it again when it opens.
struct TrainingDraftStore: @unchecked Sendable {
    var defaults = UserDefaults.standard

    func save<Draft: Encodable>(_ draft: Draft, kind: TrainingKind, instance: String) {
        defaults.set(try? JSONEncoder().encode(draft), forKey: key(kind, instance))
    }

    func load<Draft: Decodable>(_ type: Draft.Type, kind: TrainingKind, instance: String) -> Draft? {
        defaults.data(forKey: key(kind, instance)).flatMap { try? JSONDecoder().decode(Draft.self, from: $0) }
    }

    func clear(kind: TrainingKind, instance: String) {
        defaults.removeObject(forKey: key(kind, instance))
    }

    func hasDraft(kind: TrainingKind, instance: String) -> Bool {
        defaults.data(forKey: key(kind, instance)) != nil
    }

    private func key(_ kind: TrainingKind, _ instance: String) -> String {
        "trainingDraft.\(instance).\(kind.rawValue)"
    }
}
