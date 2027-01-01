import Foundation

/// Finds the most memory the app uses from now until `finish`.
struct MemoryMeter {
    let allowed = AppMemory.allowed
    private let highestBefore = AppMemory.highest
    private let sampling = Task.detached(priority: .utility) {
        var most = AppMemory.used
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(500))
            most = max(most, AppMemory.used)
        }
        return most
    }

    func finish() async -> HoldScanMemory {
        sampling.cancel()
        let sampled = await sampling.value
        // The system's own number misses no short peak, but it counts from the start of the app.
        let highest = AppMemory.highest
        return HoldScanMemory(allowed: allowed, peak: highest > highestBefore ? highest : sampled)
    }
}
