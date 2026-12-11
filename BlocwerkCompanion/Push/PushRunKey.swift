import Foundation

/// What the registration depends on; a change runs it again.
struct PushRunKey: Hashable {
    let instance: URL?
    let keyTag: String?
    let token: String?
    let isOn: Bool
    let ready: Bool
}
