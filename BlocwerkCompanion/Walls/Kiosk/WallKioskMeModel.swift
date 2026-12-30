import Foundation
import Observation

/// The reader's own place on a wall's kiosk tablet. Everybody decides for themselves alone.
@MainActor
@Observable
final class WallKioskMeModel {
    let wallId: UUID
    /// Nil until it was read, and where the instance has nothing to offer: an older one, or the reader is no member.
    private(set) var presence: KioskPresence?
    private(set) var said: WallKioskMeSaid?
    private(set) var isBusy = false
    /// Counts the changes: a read that started before one is out of date.
    @ObservationIgnored private var changes = 0

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// 4 to 8 digits, as the instance takes them.
    nonisolated static func isPin(_ text: String) -> Bool {
        (4...8).contains(text.utf8.count) && text.utf8.allSatisfy { (48...57).contains($0) }
    }

    /// Whether saving this would change what stands: listing somebody new, the PIN switch, or a new PIN.
    nonisolated static func isChange(_ presence: KioskPresence, usesPin: Bool, pin: String) -> Bool {
        !presence.appears || usesPin != presence.hasPin || (usesPin && !pin.isEmpty)
    }

    /// False when nothing was read.
    @discardableResult
    func load(_ service: (any WallAdminService)?) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        let before = changes
        do {
            let read = try await service.kioskPresence(wallId)
            guard before == changes else {
                return false
            }
            (presence, said) = (read, nil)
            return true
        } catch WallAdminError.refused, WallAdminError.notAvailable {
            if before == changes {
                presence = nil
            }
        } catch {
            // Not read: what was shown stays, and nothing is offered where nothing was.
        }
        return false
    }

    /// Lists the reader, or changes their PIN; nil: without one, which takes one from before away.
    func appear(_ service: (any WallAdminService)?, pin: String?) async {
        await change(service, to: KioskPresence(appears: true, hasPin: pin != nil)) {
            try await $0.appearOnKiosk(wallId, pin: pin)
        }
    }

    func remove(_ service: (any WallAdminService)?) async {
        await change(service, to: KioskPresence(appears: false, hasPin: false)) {
            try await $0.leaveKiosk(wallId)
        }
    }

    private func change(
        _ service: (any WallAdminService)?, to wanted: KioskPresence, _ work: (any WallAdminService) async throws -> Void
    ) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        changes += 1
        said = nil
        defer { isBusy = false }
        do {
            try await work(service)
            presence = wanted
            said = .saved(wanted)
        } catch WallAdminError.offline {
            said = await stands(service, wanted, reason: nil)
        } catch WallAdminError.failed(let reason) {
            said = await stands(service, wanted, reason: reason)
        } catch {
            said = .refused((error as? WallAdminError)?.errorDescription ?? "That did not work. Try again.")
        }
    }

    /// A change that may have been made all the same: what stands is read.
    private func stands(_ service: any WallAdminService, _ wanted: KioskPresence, reason: String?) async -> WallKioskMeSaid {
        guard let read = try? await service.kioskPresence(wallId) else {
            return .unknown(reason)
        }
        presence = read
        guard read == wanted else {
            return .unchanged(reason)
        }
        return read.hasPin ? .pinUnclear : .saved(read)
    }
}
