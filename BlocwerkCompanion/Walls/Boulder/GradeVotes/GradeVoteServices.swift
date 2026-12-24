import Foundation

/// One grade vote service per source: HTTP for an instance, the stub over the fixtures.
@MainActor
enum GradeVoteServices {
    private static var shelf = ServiceShelf<any GradeVoteService>()

    static func service(for source: any WallDataSource) -> any GradeVoteService {
        shelf.service(for: source) {
            if let http = source.instanceSource {
                HTTPGradeVoteService(client: http.client)
            } else {
                StubGradeVoteService(sample: DebugLaunch.gradeVoteSample)
            }
        }
    }
}
