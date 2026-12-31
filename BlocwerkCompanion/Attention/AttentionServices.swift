/// Which `AttentionService` the screens use: the sample with `-bwAttention`, else the active instance's.
enum AttentionServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any AttentionService)? {
        if let sample = DebugLaunch.attentionSample {
            return FixtureAttentionService.shared(sample)
        }
        return instances.client.map { HTTPAttentionService(client: $0) }
    }

    /// Whose count this is: the instance and the account. Nil when signed out.
    @MainActor
    static func owner(instances: InstanceStore, auth: AuthStore) -> String? {
        guard case .signedIn(let account) = auth.state else {
            return nil
        }
        return "\(instances.active?.absoluteString ?? "")|\(account?.id.uuidString ?? "")"
    }
}
