import Foundation

/// A finding as a group action weighs it: an answered one belongs to the group it was in when first read, since its
/// answer changes what the server says of it.
struct LookOverGroupMember {
    let now: LookOverFinding
    var first: LookOverFinding?
    let wasUsed: Bool

    var basis: LookOverFinding {
        now.isOpen ? now : first ?? now
    }

    var isUnused: Bool {
        now.isUnused && !wasUsed
    }
}
