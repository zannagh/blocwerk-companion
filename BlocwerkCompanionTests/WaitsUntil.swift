/// Asks every few milliseconds until it is so. What is waited for works on its own time, which a busy machine stretches:
/// the limit is only there to end a test that never gets there.
func waits(until isSo: () async throws -> Bool) async throws -> Bool {
    let limit = ContinuousClock.now + .seconds(60)
    while ContinuousClock.now < limit {
        if try await isSo() {
            return true
        }
        try await Task.sleep(for: .milliseconds(10))
    }
    return false
}
