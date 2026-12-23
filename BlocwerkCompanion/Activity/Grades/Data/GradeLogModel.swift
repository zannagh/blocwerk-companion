import Foundation
import Observation

/// The grade pad of a live session, or of one added afterwards: a grade is picked, then a tap on how it went saves the
/// climb. What was picked stays until the instance has it.
@MainActor
@Observable
final class GradeLogModel {
    /// The grade picked and the scale shown; the scale changes the labels, never the grade.
    private(set) var choice = SetterGradeChoice(opened: nil)
    /// The climb logged last, to be taken back.
    private(set) var last: GradeClimb?
    /// Every climb logged here and not taken back, in the order they were tapped.
    private(set) var climbs: [GradeClimb] = []
    private(set) var isBusy = false
    private(set) var error: String?

    /// The climbs that did not get through since the last one that did, one for each grade and result.
    @ObservationIgnored private var unsaved: [UnsavedClimb] = []
    private let service: any ActivityService
    private let gymId: UUID?
    private let sessionId: UUID?
    private let defaults: UserDefaults

    init(service: any ActivityService, gymId: UUID?, sessionId: UUID? = nil, defaults: UserDefaults = .standard) {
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
        await busy {
            do {
                let logged = try await service.logClimb(climb.request, gymId: gymId)
                last = logged
                climbs.append(logged)
                unsaved = []
                choice.label = nil
                NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            } catch {
                climb.mayHaveArrived = GradeLogError.mayHaveArrived(error, before: climb.mayHaveArrived)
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

    /// Takes the climb logged last back. One the instance no longer has is gone already.
    func undo() async {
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
