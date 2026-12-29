import Foundation
import Observation

/// The grade pad of a live session, or of one added afterwards: a grade is picked, then a tap on how it went saves the
/// climb. What was picked stays until the instance has it, or until it is kept on this iPhone to be sent later.
@MainActor
@Observable
final class GradeLogModel {
    /// The grade picked and the scale shown; the scale changes the labels, never the grade.
    private(set) var choice = SetterGradeChoice(opened: nil)
    /// The climb logged last, to be taken back.
    private(set) var last: GradeClimb?
    /// Every climb logged here and not taken back, in the order they were tapped.
    private(set) var climbs: [GradeClimb] = []
    /// The climb kept on this iPhone last, to be taken back.
    private(set) var kept: KeptClimb?
    private(set) var isBusy = false
    private(set) var error: String?

    /// The climbs that did not get through since the last one that did, one for each grade and result.
    @ObservationIgnored private var unsaved: [UnsavedClimb] = []
    private let service: any ActivityService
    private let gymId: UUID?
    /// The past session open here, when the climbs go into one; set again as it opens and finishes.
    var sessionId: UUID?
    private let defaults: UserDefaults
    /// Keeps a climb the instance did not answer; without one the climb is not saved and the pick stays.
    private let queue: MarkQueue?
    private let answerLimit: Duration
    private let now: () -> Date

    init(
        service: any ActivityService, gymId: UUID?, sessionId: UUID? = nil, defaults: UserDefaults = .standard,
        queue: MarkQueue? = nil, answerLimit: Duration = .seconds(8), now: @escaping () -> Date = { .now }
    ) {
        self.queue = queue
        self.answerLimit = answerLimit
        self.now = now
        self.service = service
        self.gymId = gymId
        self.sessionId = sessionId
        self.defaults = defaults
        choice.usesFont = GradeScalePreference.prefersFont(instance: service.cacheIdentity, defaults: defaults)
    }

    var grades: [String] {
        choice.usesFont ? GradeScale.fontGrades : GradeScale.vGrades
    }

    /// "Logged 6B · Send", in the scale shown.
    var lastLogged: String? {
        last.map { "Logged \(title(of: $0.grade, $0.type))" }
    }

    /// What the pad says of the climb tapped last.
    var said: String? {
        guard let kept else {
            return lastLogged
        }
        let title = title(of: kept.grade, kept.type)
        if keptIsWaiting {
            let when = queue?.isHeldForUpdate == true ? "once the app is updated" : "when there is a connection"
            return "Kept on this iPhone: \(title). It is sent \(when)."
        }
        // Sent meanwhile; one the instance refused is named by the connection pill.
        return queue?.refusals.contains { $0.boulderId == kept.requestId } == true ? nil : "Logged \(title)"
    }

    /// A kept climb can be taken back only until it was sent.
    var canUndo: Bool {
        kept == nil ? last != nil : keptIsWaiting
    }

    private var keptIsWaiting: Bool {
        kept.map { climb in queue?.entries.contains { $0.id == climb.id } == true } ?? false
    }

    /// What Undo takes back, as VoiceOver reads it.
    var undoLabel: String {
        "Undo \(kept.map { title(of: $0.grade, $0.type) } ?? lastLogged ?? "")"
    }

    /// Picks a grade; the picked one tapped again is let go.
    func pick(_ label: String) {
        guard !isBusy else {
            return
        }
        choice.label = label == choice.label ? nil : label
    }

    /// Lets the picked grade go.
    func letGo() {
        if !isBusy {
            choice.label = nil
        }
    }

    func log(_ type: AscentType) async {
        guard !isBusy, let grade = choice.grade else {
            return
        }
        let index = unsaved.firstIndex { $0.request.grade == grade && $0.request.type == type }
        var climb = index.map { unsaved.remove(at: $0) }
            ?? UnsavedClimb(request: GradeClimbRequest(grade: grade, type: type, sessionId: sessionId))
        let tappedAt = now()
        await busy {
            do {
                saved(try await send(climb.request))
            } catch {
                climb.mayHaveArrived = GradeLogError.mayHaveArrived(error, before: climb.mayHaveArrived)
                if let queue, !GradeLogError.isRefusal(error) {
                    keep(climb, at: tappedAt, in: queue)
                    return
                }
                unsaved.append(climb)
                self.error = GradeLogError.message(
                    for: error, saving: title(of: grade, type), type: type, mayHaveArrived: climb.mayHaveArrived)
                if climb.mayHaveArrived {
                    // "Logged today" then shows whether it did.
                    NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
                }
            }
        }
    }

    /// With a queue to fall back on, an answer is waited for only so long.
    private func send(_ request: GradeClimbRequest) async throws -> GradeClimb {
        let service = service
        let gymId = gymId
        guard queue != nil else {
            return try await service.logClimb(request, gymId: gymId)
        }
        return try await AnswerDeadline.run(answerLimit) { try await service.logClimb(request, gymId: gymId) }
    }

    private func saved(_ logged: GradeClimb) {
        last = logged
        kept = nil
        climbs.append(logged)
        unsaved = []
        choice.label = nil
        NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
    }

    /// The queue sends it with the same request id: had the first try arrived, it does not count twice.
    private func keep(_ climb: UnsavedClimb, at: Date, in queue: MarkQueue) {
        let request = climb.request
        let mark = QueuedMark.climb(request, gymId: gymId, at: at)
        queue.add(mark)
        kept = KeptClimb(
            id: mark.id, requestId: request.clientRequestId, grade: request.grade, type: request.type,
            mayHaveArrived: climb.mayHaveArrived)
        last = nil
        climbs.append(GradeClimb(id: mark.id, grade: request.grade, type: request.type))
        unsaved = []
        choice.label = nil
    }

    /// Takes the climb tapped last back. One the instance no longer has is gone already.
    func undo() async {
        if let kept {
            takeBack(kept)
            return
        }
        guard let climb = last else {
            return
        }
        await busy {
            do {
                do {
                    try await service.deleteClimb(climb.id, gymId: gymId)
                } catch APIError.status(404) {}
                last = nil
                climbs.removeAll { $0.id == climb.id }
                NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            } catch {
                self.error = "\(title(of: climb.grade, climb.type)) was not taken back. Please try again."
            }
        }
    }

    /// Takes a kept climb out of the queue; one on its way or gone already stays. One the instance may have all the same
    /// is not called gone: the lists are read again and show it if it is there.
    private func takeBack(_ climb: KeptClimb) {
        guard !isBusy, let queue else {
            return
        }
        kept = nil
        if queue.cancel(climb.id) {
            climbs.removeAll { $0.id == climb.id }
            error = climb.mayHaveArrived ? GradeLogError.undoneUnclear(title(of: climb.grade, climb.type)) : nil
            if climb.mayHaveArrived {
                NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            }
        } else {
            error = "\(title(of: climb.grade, climb.type)) is being sent or has been sent already, so it was not taken back."
        }
    }

    /// Shows the other scale and saves it as the account's; not saved, the pad goes back to the one before.
    func show(font: Bool) async {
        guard font != choice.usesFont else {
            return
        }
        await busy {
            use(font: font)
            do {
                try await service.saveGradeScale(usesFont: font)
                // Once more: a profile read under way meanwhile may have brought the old one back.
                use(font: font)
            } catch {
                use(font: !font)
                self.error = "The grade scale was not changed. Please try again."
            }
        }
    }

    /// The scale was changed elsewhere, on the profile.
    func follow(font: Bool) {
        if !isBusy {
            choice.usesFont = font
        }
    }

    private func use(font: Bool) {
        choice.usesFont = font
        GradeScalePreference.remember(GradeScalePreference.name(usesFont: font), instance: service.cacheIdentity, defaults: defaults)
    }

    private func title(of grade: String, _ type: AscentType) -> String {
        "\(GradeScale.label(grade, usesFont: choice.usesFont)) · \(type.rawValue)"
    }

    private func busy(_ work: () async -> Void) async {
        guard !isBusy else {
            return
        }
        isBusy = true
        error = nil
        await work()
        isBusy = false
        // Changed elsewhere meanwhile: `follow` did not listen.
        choice.usesFont = GradeScalePreference.prefersFont(instance: service.cacheIdentity, defaults: defaults)
    }
}
