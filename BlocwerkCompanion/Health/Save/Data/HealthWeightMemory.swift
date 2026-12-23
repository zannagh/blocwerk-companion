import Foundation

/// `HealthWeightState` in a file kept out of backups. One for the phone, not per account: it stands in for the weight
/// in Health, and Health is the phone's too. Signing out keeps it.
struct HealthWeightMemory: Sendable {
    /// The settings and a run that is saving use the same file.
    private static let lock = NSLock()
    /// Where earlier builds kept it: in the settings, which a backup of the iPhone contains.
    static let oldWeightKey = "healthBodyWeightKg"
    static let oldAskedKey = "healthBodyWeightAsked"

    var directory = HealthMemory().directory
    /// The suite of the old settings; nil is the app's own.
    var oldSuite: String? = nil

    var file: URL {
        directory.appending(path: "weight.json")
    }

    func read() -> HealthWeightState {
        Self.lock.withLock { moved() }
    }

    func update(_ change: (inout HealthWeightState) -> Void) throws {
        try Self.lock.withLock {
            var state = moved()
            change(&state)
            try write(state)
            forgetOld()
        }
    }

    /// Moves what an older build kept in the settings, at launch: whoever never opens the Health settings again would
    /// otherwise keep it in the backups.
    func moveOld() {
        Self.lock.withLock { _ = moved() }
    }

    /// What is kept, with an old value moved into the file first. The old one is deleted only after the file is
    /// written; until then it is still used, and moving is tried again the next time.
    private func moved() -> HealthWeightState {
        let kept = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(HealthWeightState.self, from: $0) }
        guard let old else {
            return kept ?? HealthWeightState()
        }
        let state = kept ?? old
        do {
            try write(state)
            forgetOld()
        } catch {
            HealthSaver.log.error("Could not move the body weight out of the settings: \(error.localizedDescription, privacy: .public)")
        }
        return state
    }

    private func write(_ state: HealthWeightState) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var url = file
        try JSONEncoder().encode(state).write(to: url, options: .atomic)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    private var defaults: UserDefaults {
        oldSuite.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }

    /// What an older build left in the settings, if anything.
    private var old: HealthWeightState? {
        let defaults = defaults
        guard defaults.object(forKey: Self.oldWeightKey) != nil || defaults.object(forKey: Self.oldAskedKey) != nil else {
            return nil
        }
        let kg = defaults.double(forKey: Self.oldWeightKey)
        return HealthWeightState(
            kilograms: HealthBodyWeight.range.contains(kg) ? kg : nil, asked: defaults.bool(forKey: Self.oldAskedKey))
    }

    private func forgetOld() {
        let defaults = defaults
        defaults.removeObject(forKey: Self.oldWeightKey)
        defaults.removeObject(forKey: Self.oldAskedKey)
    }
}
