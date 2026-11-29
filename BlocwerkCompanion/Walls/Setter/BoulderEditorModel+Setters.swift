import Foundation

/// The "Setter(s)" card, as the web's: on a create every member is offered and the reader is ticked; on a revise the
/// ticks replace the boulder's setters, so they are only sent once the reader changed them.
extension BoulderEditorModel {
    /// The wall's members to offer, with the reader ticked on a create.
    func offerSetters(_ members: [WallMember], reader: UUID?) {
        // An admin's member list names hidden accounts too: only the account itself is offered as a setter.
        let members = members.filter { !$0.isHiddenAccount || $0.userId == reader }
        setterOptions = members
        if !isRevise, let reader, members.contains(where: { $0.userId == reader }), !settersTouched {
            selectedSetters = [reader]
        }
    }

    func setSetter(_ userId: UUID, on: Bool) {
        settersTouched = true
        if on {
            selectedSetters.insert(userId)
        } else {
            selectedSetters.remove(userId)
        }
    }

    /// What the save sends: the ticks on a create (when members could be offered), and on a revise only if changed.
    var setterList: [UUID]? {
        let ticked = selectedSetters.sorted { $0.uuidString < $1.uuidString }
        if isRevise {
            return settersTouched ? ticked : nil
        }
        return setterOptions.isEmpty ? nil : ticked
    }
}
