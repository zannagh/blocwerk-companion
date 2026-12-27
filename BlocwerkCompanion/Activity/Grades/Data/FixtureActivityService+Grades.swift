import Foundation

/// `-bwTabSamples session,grades` shows the grade pad; with `failing` nothing is saved.
extension FixtureActivityService {
    private var isFailing: Bool {
        DebugLaunch.tabSamples?.contains("failing") == true
    }

    func takesGradeClimbs() async throws -> Bool { true }

    func startGradeSession(clientRequestId: UUID) async throws -> ClimbingSession {
        if FixtureLoggingState.refusesStart {
            throw FixtureLoggingState.refusal
        }
        return DebugLaunch.sampleSession(["grades"])
    }

    func startGymSession(gymId: UUID, clientRequestId: UUID) async throws -> ClimbingSession {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
        if FixtureLoggingState.refusesStart {
            throw FixtureLoggingState.refusal
        }
        return DebugLaunch.sampleSession(["gym"])
    }

    func addPastSession(_ session: PastSessionRequest) async throws -> SessionFinish {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
        let start = try Date(session.startedAt, strategy: Date.ISO8601FormatStyle(timeZoneSeparator: .colon))
        return Self.finish(of: ClimbingSession(
            id: UUID(), wallId: nil, startedAt: start, endedAt: start.addingTimeInterval(Double(session.minutes) * 60),
            gymId: session.gymId))
    }

    func logClimb(_ climb: GradeClimbRequest, gymId: UUID?) async throws -> GradeClimb {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
        return GradeClimb(id: UUID(), grade: GradeScale.toFont(climb.grade) ?? climb.grade, type: climb.type)
    }

    func deleteClimb(_ id: UUID, gymId: UUID?) async throws {}

    /// Answers as the instance does, with the day the request names.
    func moveClimb(_ kind: ClimbKind, id: UUID, to request: ClimbMoveRequest) async throws -> ClimbMove {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
        // The day as picked: the request's own date, whatever its offset.
        let day = try Date(String(request.at.prefix(10)), strategy: Date.ISO8601FormatStyle().year().month().day().dateSeparator(.dash))
        return ClimbMove(
            logId: id, from: "2026-12-24T16:43:00+00:00", fromIsWallClock: kind.timeIsWallClock, to: request.at,
            toIsWallClock: kind.timeIsWallClock, activityId: UUID(), sessionId: nil, oldRemoved: false,
            message: "Moved to \(ActivityFormat.formatted(day, "EEE d MMM", in: .gmt)) at Boulder Gym.")
    }

    func saveGradeScale(usesFont: Bool) async throws {
        if isFailing {
            throw URLError(.notConnectedToInternet)
        }
    }
}
