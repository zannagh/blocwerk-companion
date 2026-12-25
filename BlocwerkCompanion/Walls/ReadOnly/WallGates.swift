import Foundation

/// Which write controls the wall screens show, from whether the reader may only look (the demo wall, a share link).
/// Every read-only gate of the wall, boulder and list pages is decided here, so the tests pin each one; a read-only
/// reader gets "Sign in to …" where a control would be.
struct WallGates: Equatable, Sendable {
    let isReadOnly: Bool

    /// My Walls: New Wall, the empty list's New Wall and the join card.
    var offersNewWall: Bool { !isReadOnly }
    var offersJoinCard: Bool { !isReadOnly }

    /// The wall overview: the look-over banner, Invite/Visit (else "Sign in to invite climbers").
    var showsLookOverBanner: Bool { !isReadOnly }
    var showsInviteRow: Bool { !isReadOnly }
    /// The pages for running the wall; which of them show follows the reader's role.
    var showsManageCard: Bool { !isReadOnly }
    /// Members and Activity are pages of the wall's climbers; a read-only reader gets a sign-in page instead.
    var showsMembersPage: Bool { !isReadOnly }
    var showsActivityPage: Bool { !isReadOnly }
    /// Details: the temperature is read for the wall's climbers only.
    var showsTemperature: Bool { !isReadOnly }
    /// Author names open profiles only for a reader with an account.
    var linksProfiles: Bool { !isReadOnly }
    /// The beta videos, the attempt bar, marks, rating picker and backdate (else "Sign in to log ticks / rate").
    var showsClimberActions: Bool { !isReadOnly }
    /// The draft, historic and grade proposal section of the boulder page.
    var showsBoulderActionsSection: Bool { !isReadOnly }
    /// The boulder's activity is a climber's.
    var showsBoulderActivity: Bool { !isReadOnly }

    /// Upload and admin controls on Details: what the instance said, never for a read-only reader.
    func isAdmin(_ said: Bool) -> Bool {
        !isReadOnly && said
    }

    /// "Leave wall", or "Delete wall" for the owner: only for a member.
    func offersLeaving(isMember: Bool) -> Bool {
        !isReadOnly && isMember
    }

    /// The instance's "may edit" for a boulder; a read-only reader edits nothing, whatever it said.
    func canEdit(_ said: Bool?) -> Bool? {
        isReadOnly ? false : said
    }

    /// "New" boulder in the wall's list, which also needs holds to be made of.
    func offersNewBoulder(hasHolds: Bool) -> Bool {
        hasHolds && !isReadOnly
    }

    /// Restore from archive, where the instance would offer it.
    func offersRestore(_ offered: Bool) -> Bool {
        offered && !isReadOnly
    }

    /// The comment box: never on a draft, and "Sign in to comment" for a read-only reader.
    func acceptsComments(isDraft: Bool) -> Bool {
        !isDraft && !isReadOnly
    }

    /// "Sign in to comment" where the comment box would be.
    var offersCommentSignIn: Bool { isReadOnly }

    /// Add Variant on a boulder that is not a draft, or the sign-in prompt in its place.
    func variantLink(isDraft: Bool) -> VariantLink {
        if isDraft {
            return .none
        }
        return isReadOnly ? .signIn : .add
    }

    /// The header's edit button and Mark Variant: for who may edit (`canEdit(_:)`), on a boulder that is on the wall.
    func offersEdit(said: Bool?, isHistoric: Bool) -> Bool {
        canEdit(said) != false && !isHistoric
    }

    func offersMarkVariant(said: Bool?, isDraft: Bool, isArchived: Bool, isHistoric: Bool) -> Bool {
        !isDraft && !isArchived && !isHistoric && canEdit(said) != false
    }

    /// What stands where Add Variant would be.
    enum VariantLink: Equatable, Sendable {
        case none
        case add
        case signIn
    }
}
