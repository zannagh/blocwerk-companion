import Foundation

extension QueuedMark {
    /// The `wallId` of a climb by grade in no gym: all zeros.
    static let noGym = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))

    /// A climb by grade to be sent later, with the key of the try that got no answer and the time of the tap.
    static func climb(_ request: GradeClimbRequest, gymId: UUID?, at: Date) -> QueuedMark {
        QueuedMark(
            wallId: gymId ?? noGym, boulderId: request.clientRequestId,
            action: .logGrade(
                grade: request.grade, type: request.type, gymId: gymId, sessionId: request.sessionId,
                requestId: request.clientRequestId, at: at))
    }
}
