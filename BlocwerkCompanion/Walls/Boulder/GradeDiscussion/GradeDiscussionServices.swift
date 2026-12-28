import Foundation

/// One grade discussion service per source: HTTP for an instance, the stub over the fixtures.
@MainActor
enum GradeDiscussionServices {
    private static var shelf = ServiceShelf<any GradeDiscussionService>()

    static func service(for source: any WallDataSource) -> any GradeDiscussionService {
        shelf.service(for: source) {
            if let http = source.instanceSource {
                HTTPGradeDiscussionService(client: http.client)
            } else {
                StubGradeDiscussionService(sample: DebugLaunch.gradeVoteSample)
            }
        }
    }
}
