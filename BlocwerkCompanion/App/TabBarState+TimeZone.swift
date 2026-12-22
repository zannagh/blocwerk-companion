import Foundation

extension TabBarState {
    /// Takes the zone the instance counts days in, and reports the phone's where that is another. A refusal leaves the
    /// instance's zone in use, so "today" here is always the instance's today.
    func takeZone(
        of profile: MeProfile, phone: TimeZone = .current, report: (ProfilePatch) async throws -> MeProfile
    ) async {
        dayZone = profile.timeZone.zone
        guard let name = profile.timeZone.missing(from: phone), reportedZone != name else {
            return
        }
        let era = resets
        reportedZone = name
        guard let saved = try? await report(ProfilePatch(timeZone: name)), era == resets else {
            return
        }
        dayZone = saved.timeZone.zone
    }
}
