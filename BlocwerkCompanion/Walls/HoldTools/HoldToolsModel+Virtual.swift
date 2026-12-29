import Foundation

/// The tools for virtual holds: make one real, or join two. Both are saved at once and cannot be undone.
extension HoldToolsModel {
    func startMakeReal(_ holdId: UUID) {
        message = nil
        step = .makingReal(holdId, on: nil)
    }

    func startVirtualJoin(_ first: UUID) {
        message = nil
        step = .pickingVirtual(first)
    }

    /// A tap on a hold while a virtual one is asked about. To make it real, a tap on a hold of the photo picks that one, and
    /// a second tap takes it back. To join, only another virtual hold counts.
    func pick(_ hold: EditedHold) {
        guard !isBusy else {
            return
        }
        switch step {
        case .makingReal(let virtual, let picked) where !hold.isVirtual:
            step = .makingReal(virtual, on: picked == hold.id ? nil : hold.id)
        case .pickingVirtual(let first) where hold.isVirtual && hold.id != first:
            step = .joiningVirtual(first: first, second: hold.id)
        default:
            break
        }
    }

    func makeReal() async -> Bool {
        guard case .makingReal(let holdId, let detected) = step, let virtual else {
            return false
        }
        return await change(saying: detected == nil ? HoldToolsText.madeReal : HoldToolsText.madeOne) {
            try await virtual.client.makeActual(virtual.wallId, holdId: holdId, detected: detected)
        }
    }

    func joinVirtual() async -> Bool {
        guard case .joiningVirtual(let first, let second) = step, let virtual else {
            return false
        }
        return await change(saying: HoldToolsText.joinedVirtual) {
            try await virtual.client.joinVirtual(virtual.wallId, first: first, second: second)
        }
    }

    /// An older join or cut loses its Undo: the holds changed since.
    private func change(saying done: String, _ send: () async throws -> HoldVirtualResult) async -> Bool {
        await run {
            self.leftHoldId = try await send().holdId
            self.last = nil
            self.message = done
            self.step = .idle
        }
    }
}
