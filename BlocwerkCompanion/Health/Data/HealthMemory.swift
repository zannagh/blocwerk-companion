import Foundation

/// `HealthMemoryState` per account of an instance, in a file kept out of backups. Signing out forgets it.
struct HealthMemory: Sendable {
    var directory = URL.applicationSupportDirectory.appending(path: "health", directoryHint: .isDirectory)

    static func partition(instance: URL, account: UUID) -> String {
        "\(prefix(instance: instance))\(account.uuidString.lowercased())"
    }

    /// What the partitions of every account of `instance` start with.
    static func prefix(instance: URL) -> String {
        "\(WallCaches.partition(for: instance))-"
    }

    /// The "Save to Health" side of it.
    var saved: HealthSaveMemory {
        HealthSaveMemory(directory: directory.appending(path: "saved", directoryHint: .isDirectory))
    }

    /// Removes what is remembered for every account of `instance`, and switches off saving unless `keepsSaving`: a key
    /// that stopped working is no choice of the climber's, and signing in again to the same account carries on.
    func forget(instance: URL, keepsSaving: Bool = false) {
        if !keepsSaving {
            saved.switchOff(instance: instance)
        }
        let prefix = Self.prefix(instance: instance)
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix(prefix) {
            // A switch-off the instance has not heard of outlives the key: it is sent when this account is back.
            if read(file.deletingPathExtension().lastPathComponent).pendingOff == true {
                continue
            }
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// Whether any account of `instance` has a switch-off it has not heard of.
    func hasPendingOff(instance: URL) -> Bool {
        let prefix = Self.prefix(instance: instance)
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files.contains {
            $0.lastPathComponent.hasPrefix(prefix) && read($0.deletingPathExtension().lastPathComponent).pendingOff == true
        }
    }

    func read(_ partition: String) -> HealthMemoryState {
        guard let data = try? Data(contentsOf: file(partition)),
              let state = try? JSONDecoder().decode(HealthMemoryState.self, from: data)
        else {
            return HealthMemoryState()
        }
        return state
    }

    func update(_ partition: String, _ change: (inout HealthMemoryState) -> Void) throws {
        var state = read(partition)
        change(&state)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var url = file(partition)
        try JSONEncoder().encode(state).write(to: url, options: .atomic)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    private func file(_ partition: String) -> URL {
        directory.appending(path: "\(partition).json")
    }
}
