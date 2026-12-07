import Foundation

/// The 3D magnifier's sessions, kept across presses so the mesh pieces and the texture load once: a session stays
/// for 30 s after the last lens closed (as the web keeps its 3D memory), and only the last panel's is kept.
@MainActor
enum ScanLensSessions {
    private static var current: (key: String, session: ScanLensSession)?
    private static var drop: Task<Void, Never>?
    static let keepFor = Duration.seconds(30)

    /// The session for `key` (source, wall, panel and photo), made by `make` when there is none yet.
    static func session(for key: String, make: () -> ScanLensSession?) -> ScanLensSession? {
        drop?.cancel()
        if let current, current.key == key {
            return current.session
        }
        current = make().map { (key, $0) }
        return current?.session
    }

    /// A lens closed: the session goes unless another press takes it within `keepFor`.
    static func release() {
        drop?.cancel()
        drop = Task {
            try? await Task.sleep(for: keepFor)
            if !Task.isCancelled {
                current = nil
            }
        }
    }
}
