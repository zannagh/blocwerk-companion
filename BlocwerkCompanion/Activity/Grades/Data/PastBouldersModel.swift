import Foundation
import Observation

/// The boulders of the day a past session in a gym was on, and those picked.
@MainActor
@Observable
final class PastBouldersModel {
    private(set) var state = PastBouldersState.nothing
    var picks = PastPicks()

    let gymId: UUID
    let service: any GymService
    /// The day last asked for.
    @ObservationIgnored private var day: CalendarDay?
    @ObservationIgnored private var isUnsupported = false

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
    }

    /// The gym has boulders to tick off, or may have: only an instance without the route says no.
    var isOffered: Bool { !isUnsupported }

    /// The day is being read and something is picked, which may not have hung then.
    var isHolding: Bool {
        state == .reading && !picks.isEmpty
    }

    func readAgain() async {
        if let day {
            await read(day)
        }
    }

    /// Reads a day that was not asked for yet, or whose read failed. An answer for a day that is no longer picked is dropped.
    func read(_ day: CalendarDay) async {
        guard !isUnsupported, day != self.day || state == .failed else {
            return
        }
        self.day = day
        state = .reading
        do {
            let answer = try await service.day(day, of: gymId)
            guard day == self.day else {
                return
            }
            guard let answer else {
                isUnsupported = true
                picks.clear()
                state = .nothing
                return
            }
            picks.keepOnly(answer)
            state = .read(answer)
        } catch {
            guard day == self.day else {
                return
            }
            if error is CancellationError || Task.isCancelled {
                // Read again at the next look.
                self.day = nil
            } else {
                picks.clear()
                state = .failed
            }
        }
    }
}
