import Foundation
import Observation

/// Bars whoever left something in a gym's sections, without learning who it is. Nothing here tells whether they were
/// barred before.
@MainActor
@Observable
final class GymBarSheetModel {
    let subject: GymBarSubject
    private(set) var isDone = false
    private(set) var isBusy = false
    private(set) var error: String?

    private let gymId: UUID
    private let service: any GymService

    init(subject: GymBarSubject, gymId: UUID, service: any GymService) {
        self.subject = subject
        self.gymId = gymId
        self.service = service
    }

    static let done = "They are barred. In the gym's settings you can take down what they added, or let them take part again."
    /// The list of who is barred names no reason that tells, so reading it would settle nothing.
    static let unknown = "No answer came, so they may or may not be barred. Please try again: barring somebody twice "
        + "changes nothing."

    func bar() async {
        guard !isBusy, !isDone else {
            return
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            try await service.bar(subject, from: gymId)
            isDone = true
        } catch {
            self.error = APIError.isRefusal(error)
                ? SectionChangeError.message(for: error, failed: "Nobody was barred") : Self.unknown
        }
    }
}
