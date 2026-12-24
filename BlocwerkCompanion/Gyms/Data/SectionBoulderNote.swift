import Foundation

/// The one thing under a section boulder's head: why it is not for everybody, why nothing can be added, or that it is
/// gone.
enum SectionBoulderNote: Equatable, Sendable {
    case text(String)
    /// Instead of "You can't add anything", for somebody who only has the community rules left to agree to.
    case agreeToRules

    static func of(_ boulder: SectionBoulderDetail, mustAgreeToTerms: Bool) -> SectionBoulderNote? {
        if boulder.isTakenDown {
            return .text("This boulder was taken down. Only the gym's team and whoever added it see it.")
        }
        if boulder.isSectionClosed {
            return .text("This section is closed. Its boulders stay here to look at.")
        }
        if !boulder.mayTakePart {
            return mustAgreeToTerms ? .agreeToRules : .text("You can't add anything here right now.")
        }
        if boulder.isArchived {
            return .text("This boulder is gone from the wall. You can still log it.")
        }
        return nil
    }
}
