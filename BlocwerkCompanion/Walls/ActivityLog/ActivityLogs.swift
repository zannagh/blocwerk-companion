import Foundation

/// The activity log for a source: HTTP for an instance, the stub over the fixtures.
enum ActivityLogs {
    static func service(for source: any WallDataSource) -> any ActivityLogService {
        if let http = source.instanceSource {
            return HTTPActivityLogService(client: http.client, store: http.store)
        }
        return StubActivityLogService(source: source)
    }
}
