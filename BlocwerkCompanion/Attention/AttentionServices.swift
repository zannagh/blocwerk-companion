/// Which `AttentionService` the screens use: the sample with `-bwAttention`, else the active instance's.
enum AttentionServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any AttentionService)? {
        if let sample = DebugLaunch.attentionSample {
            return FixtureAttentionService.shared(sample)
        }
        return instances.client.map { HTTPAttentionService(client: $0) }
    }
}
